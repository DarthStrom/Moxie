/// Lets code that only has an `Any` find out whether it holds an optional.
private protocol OptionalValue {
    static var empty: Any { get }
    var flattened: Any? { get }
}

extension Optional: OptionalValue {
    fileprivate static var empty: Any { Self.none as Any }
    fileprivate var flattened: Any? { flatMap { flatten($0) } }
}

/// Removes extra layers of optional, so a `nil` that was wrapped in `Any` is `nil` again.
func flatten(_ value: Any?) -> Any? {
    guard let value else { return nil }
    guard let optional = value as? any OptionalValue else { return value }
    return optional.flattened
}

/// `()` or `nil`, for functions that can return one of them.
func emptyValue<T>(of type: T.Type) -> T? {
    if type == Void.self { return () as? T }
    return (type as? any OptionalValue.Type)?.empty as? T
}

/// Converts a flattened value to the type that a function returns, or returns `nil` if it's the wrong type.
func convert<T>(_ value: Any?, to type: T.Type) -> T? {
    guard let value else { return type == Void.self ? nil : emptyValue(of: type) }
    return value as? T
}
