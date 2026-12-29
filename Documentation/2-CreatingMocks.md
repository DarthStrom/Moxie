# Creating mocks

A mock stands in for something that your code depends on. It conforms to `Mock`, which needs an instance of `Moxie`, and to the same protocol as the real thing.

```swift
import Moxie

protocol Store {
    func price(of item: String) -> Int?
    func order(_ item: String)
}

final class MockStore: Mock, Store {
    let moxie = Moxie()

    func price(of item: String) -> Int? { call(item) }
    func order(_ item: String) { call(item) }
}
```

`call` records the call, then returns what your test stubbed. Two rules keep it working:

- **Pass every argument, in order and unchanged.** That's how stubs and verifications find the right call.
- **Don't do anything else in the function.** `when` and `verify` also run it, so any extra work would happen then too.

## Properties and subscripts

These use `call` as well. A setter passes its new value.

```swift
protocol Settings {
    var theme: String { get set }
    subscript(_ key: String) -> Int? { get }
}

final class MockSettings: Mock, Settings {
    let moxie = Moxie()

    var theme: String {
        get { call() }
        set { call(newValue) }
    }

    subscript(_ key: String) -> Int? { call(key) }
}
```

## Functions that throw

Use `callThrowing`. Functions that are `async` don't need anything special.

```swift
enum BankError: Error {
    case closed
}

protocol Bank {
    func balance(of account: Int) throws -> Int
    func transfer(_ amount: Int, to account: Int) async throws
}

final class MockBank: Mock, Bank {
    let moxie = Moxie()

    func balance(of account: Int) throws -> Int { try callThrowing(account) }
    func transfer(_ amount: Int, to account: Int) async throws { try callThrowing(amount, account) }
}
```

If the function declares which error it throws, convert the error yourself. The test then has to stub it with that type of error.

```swift
enum LockError: Error {
    case jammed
}

protocol Door {
    func open() throws(LockError)
}

final class MockDoor: Mock, Door {
    let moxie = Moxie()

    func open() throws(LockError) {
        do {
            try callThrowing()
        } catch {
            throw error as! LockError
        }
    }
}
```

## Actors and `@MainActor` types

Give the mock the same isolation as the protocol.

```swift
@MainActor protocol Screen {
    func show(_ text: String)
}

@MainActor final class MockScreen: Mock, Screen {
    let moxie = Moxie()

    func show(_ text: String) { call(text) }
}

protocol Cache: Actor {
    func entry(for key: String) -> String?
}

actor MockCache: Mock, Cache {
    let moxie = Moxie()

    func entry(for key: String) -> String? { call(key) }
}
```

## Classes

If the real thing is a class without a protocol, subclass it and override the functions that matter.

```swift
class Printer {
    func printPage(_ text: String) -> Bool {
        // Talks to a real printer.
        return true
    }
}

final class MockPrinter: Printer, Mock {
    let moxie = Moxie()

    override func printPage(_ text: String) -> Bool { call(text) }
}
```

A struct or a `final` class can't be subclassed, so it needs a protocol.

## Using a mock from several threads

A mock can be called from any thread or task, and it can conform to a `Sendable` protocol if it's a `final class` with `let moxie`.

The compiler can't check that the values passing through a mock are safe to share. If you stub an object that isn't `Sendable` and then call the mock from several threads, protecting that object is up to you.
