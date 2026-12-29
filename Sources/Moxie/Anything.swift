import Foundation

/// A type that `anything()` can stand in for.
///
/// Swift needs a real value to pass to the mock, so choose a `placeholder` that tests are unlikely to use.
///
/// ```swift
/// extension User: PlaceholderProviding {
///     static var placeholder: User { User(name: "placeholder") }
/// }
/// ```
public protocol PlaceholderProviding {
    static var placeholder: Self { get }
}

/// Matches any argument in a call inside `when` or `verify`.
///
/// ```swift
/// when(store.get(anything()), thenReturn: Item("Pie"))
/// try verify(store.add(anything()), times: 0)
/// ```
public func anything<T: PlaceholderProviding>(file: StaticString = #fileID, line: UInt = #line) -> T {
    anything(placeholder: T.placeholder, file: file, line: line)
}

/// Matches any argument in a call inside `when` or `verify`, for types that can't be `PlaceholderProviding`,
/// such as closures and protocols.
///
/// - Parameter placeholder: Any value of the right type. It's only used to make the call.
public func anything<T>(placeholder: T, file: StaticString = #fileID, line: UInt = #line) -> T {
    guard let rehearsal = Rehearsal.current else {
        stop(Message.anythingOutsideRehearsal, at: SourceLocation(file: file, line: line))
    }
    return rehearsal.standIn(for: placeholder)
}

/// The placeholder for `type`, if it's known to have one.
func knownPlaceholder<T>(for type: T.Type) -> T? {
    (type as? any PlaceholderProviding.Type)?.placeholder as? T
}

// MARK: - Placeholders for common types

// Unlikely values, so that a real argument such as 0 or "" isn't mistaken for a placeholder.

extension PlaceholderProviding where Self: FixedWidthInteger {
    public static var placeholder: Self { Self(truncatingIfNeeded: 0x5EED_FACE_D0E5_A7B9 as UInt64) }
}

extension Int: PlaceholderProviding {}
extension Int8: PlaceholderProviding {}
extension Int16: PlaceholderProviding {}
extension Int32: PlaceholderProviding {}
extension Int64: PlaceholderProviding {}
extension UInt: PlaceholderProviding {}
extension UInt8: PlaceholderProviding {}
extension UInt16: PlaceholderProviding {}
extension UInt32: PlaceholderProviding {}
extension UInt64: PlaceholderProviding {}

extension Float: PlaceholderProviding {
    public static var placeholder: Float { -8_675_309.5 }
}

extension Double: PlaceholderProviding {
    public static var placeholder: Double { -8_675_309.25 }
}

extension CGFloat: PlaceholderProviding {
    public static var placeholder: CGFloat { -8_675_309.25 }
}

extension Decimal: PlaceholderProviding {
    public static var placeholder: Decimal { -8_675_309.25 }
}

extension String: PlaceholderProviding {
    public static var placeholder: String { "<anything>" }
}

/// `Bool` has no unlikely value. `Rehearsal` tells a real one from a placeholder by trying both.
extension Bool: PlaceholderProviding {
    public static var placeholder: Bool { false }
}

extension Date: PlaceholderProviding {
    public static var placeholder: Date { Date(timeIntervalSince1970: -8_675_309.25) }
}

extension URL: PlaceholderProviding {
    public static var placeholder: URL { URL(string: "moxie://anything")! }
}

extension UUID: PlaceholderProviding {
    public static var placeholder: UUID { UUID(uuidString: "5EEDFACE-D0E5-4A7B-9A11-A5E9A7E5A1AD")! }
}

extension Data: PlaceholderProviding {
    public static var placeholder: Data { Data("<anything>".utf8) }
}

// `nil` and empty collections are common arguments, so these are only empty if there's nothing to put in them.

extension Optional: PlaceholderProviding {
    public static var placeholder: Self { knownPlaceholder(for: Wrapped.self) }
}

extension Array: PlaceholderProviding {
    public static var placeholder: Self { knownPlaceholder(for: Element.self).map { [$0] } ?? [] }
}

extension Set: PlaceholderProviding {
    public static var placeholder: Self { knownPlaceholder(for: Element.self).map { [$0] } ?? [] }
}

extension Dictionary: PlaceholderProviding {
    public static var placeholder: Self {
        guard let key = knownPlaceholder(for: Key.self), let value = knownPlaceholder(for: Value.self) else { return [:] }
        return [key: value]
    }
}
