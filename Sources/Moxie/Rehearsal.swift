// MARK: - when

/// Stubs a call to a mock, for the arguments given.
///
/// ```swift
/// when(store.get(1), thenReturn: Item("Pie"))
/// ```
///
/// The call isn't recorded. If several stubs match a call, the most recent one is used.
///
/// - Parameters:
///     - call:       The call to stub. Use `anything()` for arguments that don't matter.
///     - thenReturn: One or more values to return, in order. The last one repeats.
public func when<T>(
    _ call: @autoclosure () throws -> T,
    thenReturn first: T, _ rest: T...,
    file: StaticString = #fileID, line: UInt = #line
) {
    let rehearsal = Rehearsal(stubbing: [first] + rest, at: SourceLocation(file: file, line: line))
    rehearsal.run(call)
    rehearsal.addStubbing()
}

/// Stubs a call to a mock to throw an error, for the arguments given.
///
/// ```swift
/// when(try store.load(2), thenThrow: StoreError.missing)
/// ```
public func when<T>(
    _ call: @autoclosure () throws -> T,
    thenThrow error: any Error,
    file: StaticString = #fileID, line: UInt = #line
) {
    let rehearsal = Rehearsal(.stubbing([.throwError(error)]), at: SourceLocation(file: file, line: line))
    rehearsal.run(call)
    rehearsal.addStubbing()
}

/// The same as the other `when`, for `async` tests.
///
/// ```swift
/// await when(store.get(1), thenReturn: Item("Pie"))
/// await when(await store.fetch(1), thenReturn: Item("Pie"))
/// ```
public func when<T>(
    _ call: @autoclosure () async throws -> T,
    thenReturn first: T, _ rest: T...,
    isolation: isolated (any Actor)? = #isolation,
    file: StaticString = #fileID, line: UInt = #line
) async {
    let rehearsal = Rehearsal(stubbing: [first] + rest, at: SourceLocation(file: file, line: line))
    await rehearsal.run(isolation: isolation, call)
    rehearsal.addStubbing()
}

/// The same as the other `when`, for `async` tests.
///
/// ```swift
/// await when(try await store.fetch(2), thenThrow: StoreError.missing)
/// ```
public func when<T>(
    _ call: @autoclosure () async throws -> T,
    thenThrow error: any Error,
    isolation: isolated (any Actor)? = #isolation,
    file: StaticString = #fileID, line: UInt = #line
) async {
    let rehearsal = Rehearsal(.stubbing([.throwError(error)]), at: SourceLocation(file: file, line: line))
    await rehearsal.run(isolation: isolation, call)
    rehearsal.addStubbing()
}

// MARK: - verify

/// Checks that a call was made to a mock with the arguments given.
///
/// ```swift
/// try verify(store.add("Pie"))
/// try verify(store.add(anything()), times: 2)
/// ```
///
/// The call written here isn't recorded.
///
/// - Parameters:
///     - call:  The call to look for. Use `anything()` for arguments that don't matter.
///     - times: How many times it must have been made. If it's `nil`, once or more.
///
/// - Throws: `VerificationError`, which lists the calls that were made instead.
public func verify<T>(
    _ call: @autoclosure () throws -> T,
    times: Int? = nil,
    file: StaticString = #fileID, line: UInt = #line
) throws {
    let rehearsal = Rehearsal(.verifying, at: SourceLocation(file: file, line: line))
    rehearsal.run(call)
    try rehearsal.checkInvocations(times: times)
}

/// The same as the other `verify`, for `async` tests.
///
/// ```swift
/// try await verify(store.add("Pie"))
/// try await verify(await store.save("Pie"))
/// ```
public func verify<T>(
    _ call: @autoclosure () async throws -> T,
    times: Int? = nil,
    isolation: isolated (any Actor)? = #isolation,
    file: StaticString = #fileID, line: UInt = #line
) async throws {
    let rehearsal = Rehearsal(.verifying, at: SourceLocation(file: file, line: line))
    await rehearsal.run(isolation: isolation, call)
    try rehearsal.checkInvocations(times: times)
}

/// Thrown by `verify` when the call it looks for wasn't made.
public struct VerificationError: Error, CustomStringConvertible {
    public let description: String
}

// MARK: - Rehearsal

struct SourceLocation {
    let file: StaticString
    let line: UInt
}

/// Runs the call written inside `when` or `verify`, to find out which mock, function, and arguments it uses.
///
/// While it runs, the mock reports its call here instead of recording it.
///
/// It's only `@unchecked` because the values being stubbed can be of any type. The rest is constant or locked.
final class Rehearsal: @unchecked Sendable {

    enum Purpose {
        case stubbing([Outcome])
        case verifying
    }

    /// Thrown by a mocked function to end the rehearsal, when there is no value that it could return.
    struct NothingToReturn: Error {}

    /// What happened the first or second time that the call ran.
    private struct Pass {
        var calls: [(moxie: Moxie, invocation: MockInvocation)] = []
        var placeholders: [Any?] = []

        /// Whether a real `false` could be mistaken for the placeholder of a `Bool`.
        var needsAnotherPass: Bool {
            guard calls.count == 1 else { return false }
            let placeholders = placeholders.count { $0 as? Bool == false }
            return placeholders > 0 && calls[0].invocation.parameters.count { $0 as? Bool == false } > placeholders
        }
    }

    /// The rehearsal that the current task is running, if any. Other tasks, such as parallel tests, don't see it.
    @TaskLocal static var current: Rehearsal?

    let location: SourceLocation
    private let purpose: Purpose
    private let passes = Locked([Pass]())

    init(_ purpose: Purpose, at location: SourceLocation) {
        self.purpose = purpose
        self.location = location
    }

    convenience init<T>(stubbing values: [T], at location: SourceLocation) {
        self.init(.stubbing(values.map { .returnValue(flatten($0)) }), at: location)
    }

    func run<T>(_ call: () throws -> T) {
        while startPass() {
            Self.$current.withValue(self) { _ = try? call() }
        }
    }

    func run<T>(isolation: isolated (any Actor)?, _ call: () async throws -> T) async {
        while startPass() {
            await Self.$current.withValue(self) { _ = try? await call() }
        }
    }

    private func startPass() -> Bool {
        passes.withLock { passes in
            guard passes.isEmpty || passes.count == 1 && passes[0].needsAnotherPass else { return false }
            passes.append(Pass())
            return true
        }
    }

    // MARK: Called by the mock and by anything()

    /// Notes a call to a mock, and returns or throws something so that the call can finish.
    func answer<T>(_ invocation: MockInvocation, on moxie: Moxie) throws -> T {
        passes.withLock { $0[$0.count - 1].calls.append((moxie, invocation)) }

        switch purpose {
        case .stubbing(let outcomes):
            for case .returnValue(let value) in outcomes where convert(value, to: T.self) == nil {
                stop(Message.wrongType(invocation.name, returns: T.self, stubbedWith: value, whileRehearsing: true))
            }
            return convert(try outcomes[0].result(for: []), to: T.self)!
        case .verifying:
            if let nothing = emptyValue(of: T.self) { return nothing }

            let outcomes = moxie.stubbings(of: invocation.name).reversed().flatMap(\.outcomes)
            for case .returnValue(let value) in outcomes {
                if let value = convert(value, to: T.self) { return value }
            }
            if let placeholder = knownPlaceholder(for: T.self) { return placeholder }
            for case .throwError(let error) in outcomes { throw error }
            throw NothingToReturn()
        }
    }

    /// Notes that `anything()` was used, and returns the value to pass to the mock in its place.
    func standIn<T>(for placeholder: T) -> T {
        passes.withLock { passes in
            var value = placeholder
            if flatten(placeholder) is Bool {
                let isSecondPass = passes.count == 2
                value = isSecondPass as! T
            }
            passes[passes.count - 1].placeholders.append(flatten(value))
            return value
        }
    }

    // MARK: Using the result

    func addStubbing() {
        guard case .stubbing(let outcomes) = purpose else { return }
        let (moxie, function, arguments) = rehearsedCall()
        moxie.add(Stubbing(function: function, arguments: arguments, outcomes: outcomes))
    }

    func checkInvocations(times: Int?) throws {
        let (moxie, function, arguments) = rehearsedCall()
        let invocations = moxie.allInvocations(of: function)
        let count = invocations.count { arguments.matches($0.parameters) }

        guard times.map({ $0 == count }) ?? (count > 0) else {
            throw VerificationError(description: Message.unsatisfied(
                function, arguments, times: times, invocations: invocations, at: location))
        }
    }

    /// The one mock call that was made, and the arguments to look for.
    private func rehearsedCall() -> (moxie: Moxie, function: String, arguments: ArgumentPattern) {
        let passes = passes.withLock { $0 }
        let calls = passes[0].calls
        guard calls.count == 1 else {
            stop(Message.wrongNumberOfCalls(calls.map(\.invocation.name)), at: location)
        }
        let (moxie, invocation) = calls[0]

        let replaced = argumentsFromAnything(in: passes)
        let expected = invocation.parameters.enumerated().map { index, argument -> ExpectedArgument in
            if replaced.contains(index) { return .anything }
            guard let expected = ExpectedArgument(argument) else {
                stop(Message.cannotCompare(argument), at: location)
            }
            return expected
        }
        return (moxie, invocation.name, ArgumentPattern(arguments: expected))
    }

    /// The positions of the arguments that were written as `anything()`.
    private func argumentsFromAnything(in passes: [Pass]) -> Set<Int> {
        let (_, invocation) = passes[0].calls[0]
        let arguments = invocation.parameters
        let placeholders = passes[0].placeholders
        let secondArguments = passes.count == 2 ? passes[1].calls.first?.invocation.parameters : nil

        var positions = Set<Int>()
        for placeholder in placeholders {
            var matches = arguments.indices.filter { looksTheSame(placeholder, arguments[$0]) }
            if placeholder is Bool, let secondArguments, secondArguments.count == arguments.count {
                // The placeholder was `true` the second time, so an argument that is still `false` is a real one.
                matches.removeAll { looksTheSame(placeholder, secondArguments[$0]) }
            }

            let expectedMatches = placeholders.count { looksTheSame(placeholder, $0) }
            if matches.count < expectedMatches {
                stop(Message.anythingNotReceived(by: invocation.name), at: location)
            }
            if matches.count > expectedMatches {
                stop(Message.ambiguousAnything(in: invocation.name), at: location)
            }
            positions.formUnion(matches)
        }
        return positions
    }

    private func looksTheSame(_ placeholder: Any?, _ argument: Any?) -> Bool {
        if let placeholder = ExpectedArgument(placeholder) { return placeholder.matches(argument) }
        // Neither can be compared, so the best available check is whether they are the same kind of value.
        guard let placeholder, let argument else { return false }
        return type(of: placeholder) == type(of: argument)
    }
}
