import Foundation

/// A value that only one thread can use at a time.
///
/// It is `Sendable` whatever it holds, because mocks have to accept arguments and return values of any type.
/// The compiler can't check that those are safe to share between threads.
final class Locked<Value>: @unchecked Sendable {
    private let lock = NSLock()
    private var value: Value

    init(_ value: Value) {
        self.value = value
    }

    func withLock<Result>(_ body: (inout Value) throws -> Result) rethrows -> Result {
        lock.lock()
        defer { lock.unlock() }
        return try body(&value)
    }
}
