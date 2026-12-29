/// The arguments that a stub or a verification accepts.
struct ArgumentPattern {
    /// `nil` accepts any arguments, however many there are.
    let arguments: [ExpectedArgument]?

    static var anyArguments: ArgumentPattern { ArgumentPattern(arguments: nil) }

    var acceptsEverything: Bool {
        guard let arguments else { return true }
        return arguments.allSatisfy { argument in
            if case .anything = argument { true } else { false }
        }
    }

    func matches(_ actual: [Any?]) -> Bool {
        guard let arguments else { return true }
        return arguments.count == actual.count && zip(arguments, actual).allSatisfy { $0.matches($1) }
    }
}

enum ExpectedArgument {
    case anything
    case noValue
    case equalTo(Any)
    case sameObject(AnyObject)
    case sameType(Any.Type)

    /// Fails if there is no way to compare `value`, such as when it's a closure.
    init?(_ value: Any?) {
        guard let value else {
            self = .noValue
            return
        }
        if value is any Equatable {
            self = .equalTo(value)
        } else if let type = value as? Any.Type {
            self = .sameType(type)
        } else if type(of: value) is AnyClass {
            self = .sameObject(value as AnyObject)
        } else {
            return nil
        }
    }

    func matches(_ actual: Any?) -> Bool {
        if case .anything = self { return true }
        guard let actual else {
            if case .noValue = self { return true } else { return false }
        }

        switch self {
        case .anything:
            return true
        case .noValue:
            return false
        case .equalTo(let expected):
            // It was `Equatable` when this was created. If it isn't now, its `==` belongs to an actor
            // that the code calling the mock isn't on.
            guard let expected = expected as? any Equatable else { stop(Message.cannotCompare(expected)) }
            return isEqual(expected, to: actual)
        case .sameObject(let expected):
            return type(of: actual) is AnyClass && actual as AnyObject === expected
        case .sameType(let expected):
            return actual as? Any.Type == expected
        }
    }

    private func isEqual<T: Equatable>(_ expected: T, to actual: Any) -> Bool {
        actual as? T == expected
    }
}

extension String {
    /// Whether this names `function`, which may be a full name such as `get(_:)`.
    ///
    /// The short name `get` stands for every function called `get`.
    func names(_ function: String) -> Bool {
        self == function || self == function.prefix { $0 != "(" }
    }
}
