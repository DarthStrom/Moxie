/// What a stubbed function does when it's called.
enum Outcome {
    case returnValue(Any?)
    case throwError(any Error)
    case run(([Any?]) throws -> Any?)

    func result(for arguments: [Any?]) throws -> Any? {
        switch self {
        case .returnValue(let value): return value
        case .throwError(let error): throw error
        case .run(let action): return flatten(try action(arguments))
        }
    }

    /// Whether a function that returns nothing can use this.
    ///
    /// A property's getter and setter have the same name, so a value stubbed for the getter also reaches the setter.
    var appliesToVoidFunctions: Bool {
        if case .returnValue(let value) = self { value is Void } else { true }
    }
}

struct Stubbing {
    /// A full name such as `get(_:)`, or a short one such as `get`.
    let function: String
    let arguments: ArgumentPattern
    /// Never empty. The last one repeats.
    private(set) var outcomes: [Outcome]

    init(function: String, arguments: ArgumentPattern = .anyArguments, outcomes: [Outcome]) {
        self.function = function
        self.arguments = arguments
        self.outcomes = outcomes
    }

    func matches(_ invocation: MockInvocation) -> Bool {
        function.names(invocation.name) && arguments.matches(invocation.parameters)
    }

    /// Whether this answers every call that `other` could.
    func replaces(_ other: Stubbing) -> Bool {
        function.names(other.function) && arguments.acceptsEverything
    }

    mutating func nextOutcome() -> Outcome {
        outcomes.count > 1 ? outcomes.removeFirst() : outcomes[0]
    }
}
