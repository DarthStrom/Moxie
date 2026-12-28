/// Stops the whole test run. Used for mistakes in a test or a mock that leave no sensible way to continue.
func stop(_ message: String, at location: SourceLocation? = Rehearsal.current?.location) -> Never {
    if let location {
        fatalError("Moxie: \(message)", file: location.file, line: location.line)
    }
    fatalError("Moxie: \(message)")
}

/// The text of everything Moxie tells people.
enum Message {

    // MARK: - Verification

    static func unsatisfied(
        _ function: String, _ arguments: ArgumentPattern, times: Int?,
        invocations: [MockInvocation], at location: SourceLocation
    ) -> String {
        let count = times.map { " " + counted($0, "time") } ?? ""
        let calls = invocations.map { "\n    - called with `\(list($0.parameters))`." }.joined()
        return """
            Unsatisfied verification of `\(function)` at \(location.file):\(location.line).

              Wanted:
                - called with `\(describe(arguments))`\(count).

              \(calls.isEmpty ? "But it was never called." : "All calls, in order:" + calls)
            """
    }

    // MARK: - Interactions

    static func interactions(stubbings: [Stubbing], invocations: [MockInvocation]) -> String {
        let stubbingLines = stubbings.flatMap { stubbing in
            stubbing.outcomes.map { "\n  - \(describe($0))\(describeCondition(of: stubbing))." }
        }
        let invocationLines = invocations.map { invocation in
            "\n  - Called with `\(invocation.parameters.map { $0.map { "\($0)" } ?? "nil" })`."
        }

        var text = "This function has \(counted(stubbingLines.count, "stubbing"))"
            + " and \(counted(invocationLines.count, "invocation"))."
        if !stubbingLines.isEmpty { text += "\n\n  Stubbings:" + stubbingLines.joined() }
        if !invocationLines.isEmpty { text += "\n\n  Invocations:" + invocationLines.joined() }
        return text
    }

    // MARK: - Mistakes in stubs

    static func noMatchingStub(for invocation: MockInvocation, stubbings: [Stubbing]) -> String {
        """
        `\(invocation.name)` was called with `\(list(invocation.parameters))`, but has no stub for that, \
        and Moxie can't make up a value to return.

        \(interactions(stubbings: stubbings, invocations: []))
        """
    }

    static func wrongType(
        _ function: String, returns type: Any.Type, stubbedWith value: Any?, whileRehearsing: Bool = false
    ) -> String {
        let stubbed = value.map { "`\(show($0))`, which is a `\(Swift.type(of: $0))`" } ?? "`nil`"
        let hint = whileRehearsing ? " If that isn't the function you meant to stub, call it before `when`." : ""
        return "`\(function)` returns `\(type)`, but was stubbed with \(stubbed).\(hint)"
    }

    static func cannotThrow(_ function: String, _ error: any Error) -> String {
        """
        `\(function)` was stubbed to throw `\(show(error))`, but it can't throw. \
        If the real function can, use `callThrowing` in the mock.
        """
    }

    static func valueCannotUseStub(_ function: String) -> String {
        """
        `\(function)` was stubbed with an error or a closure, which `value(forFunction:)` can't use. \
        Change the mock to use `call` or `callThrowing`.
        """
    }

    // MARK: - Mistakes inside `when` and `verify`

    static func wrongNumberOfCalls(_ functions: [String]) -> String {
        if functions.isEmpty {
            return """
                there is no mock call inside this `when` or `verify`. \
                The mocked function has to use `call` or `callThrowing`.
                """
        }
        let names = functions.map { "`\($0)`" }.joined(separator: ", ")
        return """
            there is more than one mock call inside this `when` or `verify`: \(names). \
            Make the others first, and pass their results.
            """
    }

    static func cannotRehearse(_ function: String) -> String {
        """
        `\(function)` uses `record` or `value`, which don't work with `when` and `verify`. \
        Change the mock to use `call` or `callThrowing`.
        """
    }

    static func cannotVerify(_ function: String, returning type: Any.Type) -> String {
        """
        `verify` needs to run `\(function)`, but it returns `\(type)` and has no stub. \
        Stub it first, or use `invocations(forFunction: "\(function)")`.
        """
    }

    static func cannotCompare(_ value: Any) -> String {
        let type = type(of: value)
        return """
            can't compare arguments of type `\(type)`. If it isn't `Equatable`, make it `Equatable` or use \
            `anything(placeholder:)`. If it is, its `==` belongs to another actor, so mark the type `nonisolated`.
            """
    }

    static let anythingOutsideRehearsal = "`anything()` only works in a call inside `when` or `verify`."

    static func anythingNotReceived(by function: String) -> String {
        """
        `\(function)` didn't receive the value of `anything()`. Use `anything()` as a whole argument, \
        and have the mock pass its arguments to `call` unchanged.
        """
    }

    static func ambiguousAnything(in function: String) -> String {
        """
        can't tell which argument of `\(function)` is `anything()`, because another one has the same value \
        as the placeholder. Use `anything(placeholder:)` with a different value.
        """
    }

    // MARK: - Pieces

    private static func describe(_ outcome: Outcome) -> String {
        switch outcome {
        case .returnValue(let value): "Return `\(value.map { "\($0)" } ?? "nil")`"
        case .throwError(let error): "Throw `\(error)`"
        case .run: "Run a closure"
        }
    }

    private static func describeCondition(of stubbing: Stubbing) -> String {
        stubbing.arguments.arguments == nil ? "" : " when called with `\(describe(stubbing.arguments))`"
    }

    private static func describe(_ pattern: ArgumentPattern) -> String {
        guard let arguments = pattern.arguments else { return "(...)" }
        return "(" + arguments.map(describe).joined(separator: ", ") + ")"
    }

    private static func describe(_ argument: ExpectedArgument) -> String {
        switch argument {
        case .anything: "anything()"
        case .noValue: "nil"
        case .equalTo(let value): show(value)
        case .sameObject(let object): show(object)
        case .sameType(let type): show(type)
        }
    }

    private static func list(_ arguments: [Any?]) -> String {
        "(" + arguments.map { $0.map(show) ?? "nil" }.joined(separator: ", ") + ")"
    }

    private static func show(_ value: Any) -> String {
        String(reflecting: value)
    }

    private static func counted(_ count: Int, _ noun: String) -> String {
        "\(count) \(noun)\(count == 1 ? "" : "s")"
    }
}
