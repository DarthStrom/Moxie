/// Holds the stubs of a mock and the calls made to it.
///
/// It can be used from any thread. The compiler can't check that the arguments and return values
/// that pass through it are safe to share between threads.
public final class Moxie: Sendable {

    private struct State {
        var stubbings: [Stubbing] = []
        var invocations: [MockInvocation] = []

        /// The next outcome of the most recent stub that satisfies `isMatch`.
        mutating func takeOutcome(where isMatch: (Stubbing) -> Bool) -> Outcome? {
            guard let index = stubbings.lastIndex(where: isMatch) else { return nil }
            return stubbings[index].nextOutcome()
        }
    }

    private let state = Locked(State())

    public init() {}

    /// Sets a return value for a stubbed function call.
    ///
    /// - Parameters:
    ///     - function:       The name of the stubbed function.
    ///     - return:         An array containing the values to return when the stubbed function is called.
    ///                             The last value is returned repeatedly thereafter. If it's empty, which is
    ///                             the default, the function's stubs are removed.
    public func stub<T>(function: String, return values: [T] = []) {
        if values.isEmpty {
            changeStubbings { $0.removeAll { function.names($0.function) } }
        } else {
            add(Stubbing(function: function, outcomes: values.map { .returnValue(flatten($0)) }))
        }
    }

    /// The value that has been specified for the stubbed function.
    ///
    /// Stops the test if the specified value isn't a `T`.
    ///
    /// - Parameters:
    ///     - forFunction:    The name of the stubbed function.
    ///
    /// - Returns: The previously specified value (via `stub`) for the function call or `nil` if none was specified.
    public func value<T>(forFunction function: String) -> T? {
        stopIfRehearsing(function)

        let outcome = state.withLock { state in
            state.takeOutcome { $0.function.names(function) && $0.arguments.acceptsEverything }
        }
        switch outcome {
        case nil, .returnValue(nil):
            return nil
        case .returnValue(let value?):
            guard let value = value as? T else { stop(Message.wrongType(function, returns: T.self, stubbedWith: value)) }
            return value
        case .throwError, .run:
            stop(Message.valueCannotUseStub(function))
        }
    }

    /// The number of invocations for the function.
    ///
    /// - Parameters:
    ///     - forFunction: The name of the invoked function.
    ///
    /// - Returns: The number of invocations of the function.
    public func invocations(forFunction function: String) -> Int {
        allInvocations(of: function).count
    }

    /// Was the function invoked?
    ///
    /// - Parameters:
    ///     - function: The name of the invoked function.
    ///
    /// - Returns: `true` if the number of invocations is one or more.
    public func invoked(function: String) -> Bool {
        invocations(forFunction: function) > 0
    }

    /// The parameters for a function invocation.
    ///
    /// - Parameters:
    ///     - forFunction: The name of the invoked function.
    ///     - invocation: The ordinal number of the invocation (1-based, default 1)
    /// - Returns: The parameters for the invocation in an array
    public func parameters(forFunction function: String, invocation: Int = 1) -> [Any?] {
        let invocations = allInvocations(of: function)
        guard invocations.indices.contains(invocation - 1) else { return [] }
        return invocations[invocation - 1].parameters
    }

    /// Records that a function was invoked with the given parameters.
    ///
    /// - Parameters:
    ///     - function:      The name of the invoked function.
    ///     - wasCalledWith: An array containing the parameters of the invoked function.
    public func record(function: String, wasCalledWith parameters: [Any?] = []) {
        stopIfRehearsing(function)
        state.withLock { $0.invocations.append(MockInvocation(name: function, parameters: parameters)) }
    }

    /// A description of interactions with the mocked function.
    ///
    /// - Parameter withFunction: The name of the mocked function.
    ///
    /// - Returns: A description of interactions.
    public func interactions(withFunction function: String) -> String {
        Message.interactions(stubbings: stubbings(of: function), invocations: allInvocations(of: function))
    }

    /// Removes all stubs and recorded calls.
    public func reset() {
        // Returned so that the old values are released outside the lock, in case releasing them calls this mock.
        _ = state.withLock { state in
            let old = state
            state = State()
            return old
        }
    }

    // MARK: - Answering calls

    /// Records a call to the mock and returns what was stubbed for it, or throws the stubbed error.
    func respond<T>(to function: String, with arguments: [Any?]) throws -> T {
        let invocation = MockInvocation(name: function, parameters: arguments.map { flatten($0) })
        if let rehearsal = Rehearsal.current {
            return try rehearsal.answer(invocation, on: self)
        }

        let returnsNothing = T.self == Void.self
        // In one step, so that calls on other threads can't get in between. This compares the arguments while holding
        // the lock, so an `==` that calls this mock would wait forever.
        let outcome = state.withLock { state in
            state.invocations.append(invocation)
            return state.takeOutcome {
                $0.matches(invocation) && (!returnsNothing || $0.outcomes[0].appliesToVoidFunctions)
            }
        }

        // Closure stubs run here, outside the lock, so that they can use this mock.
        let value = try outcome?.result(for: invocation.parameters)
        if returnsNothing || outcome == nil {
            guard let nothing = emptyValue(of: T.self) else {
                stop(Message.noMatchingStub(for: invocation, interactions: interactions(withFunction: function)))
            }
            return nothing
        }
        guard let result = convert(value, to: T.self) else {
            stop(Message.wrongType(function, returns: T.self, stubbedWith: value))
        }
        return result
    }

    /// The same as `respond`, for functions that can't throw.
    func respondWithoutThrowing<T>(to function: String, with arguments: [Any?]) -> T {
        do {
            return try respond(to: function, with: arguments)
        } catch is Rehearsal.NothingToReturn {
            stop(Message.cannotVerify(function, returning: T.self))
        } catch {
            stop(Message.cannotThrow(function, error))
        }
    }

    // MARK: - Stubs and calls

    func add(_ stubbing: Stubbing) {
        changeStubbings { stubbings in
            stubbings.removeAll { stubbing.replaces($0) }
            stubbings.append(stubbing)
        }
    }

    /// The stubs that apply to `function`, oldest first.
    func stubbings(of function: String) -> [Stubbing] {
        state.withLock { $0.stubbings }.filter { $0.function.names(function) || function.names($0.function) }
    }

    /// The recorded calls to `function`, oldest first.
    func allInvocations(of function: String) -> [MockInvocation] {
        state.withLock { $0.invocations }.filter { function.names($0.name) }
    }

    private func changeStubbings(_ change: (inout [Stubbing]) -> Void) {
        // Returned for the same reason as in `reset`.
        _ = state.withLock { state in
            let old = state.stubbings
            change(&state.stubbings)
            return old
        }
    }

    private func stopIfRehearsing(_ function: String) {
        if Rehearsal.current != nil { stop(Message.cannotRehearse(function)) }
    }
}
