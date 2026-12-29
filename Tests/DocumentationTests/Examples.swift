// The types that README.md and the guides in Documentation/ use in their examples.

import Moxie

// MARK: - README.md and 2-CreatingMocks.md

protocol Store {
    func price(of item: String) -> Int?
    func order(_ item: String)
}

struct Shopper {
    let store: any Store

    func buy(_ item: String, budget: Int) {
        guard let price = store.price(of: item), price <= budget else { return }
        store.order(item)
    }
}

final class MockStore: Mock, Store {
    let moxie = Moxie()

    func price(of item: String) -> Int? { call(item) }
    func order(_ item: String) { call(item) }
}

// MARK: - 2-CreatingMocks.md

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

// MARK: - 3-Stubbing.md

struct Email: Equatable {
    let text: String
}

protocol Mailer {
    func send(_ email: Email, then finish: @escaping (Bool) -> Void) -> Int?
}

extension Email: PlaceholderProviding {
    static var placeholder: Email { Email(text: "placeholder") }
}

final class MockMailer: Mock, Mailer {
    let moxie = Moxie()

    func send(_ email: Email, then finish: @escaping (Bool) -> Void) -> Int? { call(email, finish) }
}
