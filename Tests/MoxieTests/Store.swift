import Moxie

struct Item: Equatable, Sendable {
    let name: String

    init(_ name: String) {
        self.name = name
    }
}

/// Can't be compared.
struct Coupon: Sendable {
    let percent: Int
}

enum StoreError: Error {
    case missing
    case closed
}

/// The error that a failed `verify` throws. `#expect(throws:)` only returns it in Swift 6.1 or later.
func verificationError(from verification: () throws -> Void) -> VerificationError? {
    do {
        try verification()
        return nil
    } catch {
        return error as? VerificationError
    }
}

protocol Store: Sendable {
    func add(_ item: String)
    func move(_ item: String, to shelf: Int)
    func get(_ index: Int) -> Item?
    func price(of item: String) -> Int
    func find(_ name: String?) -> Item?
    func apply(_ coupon: Coupon) -> Int
    func load(_ id: Int) throws -> Item
    func close() throws
    func fetch(_ id: Int) async throws -> Item
    func save(_ item: Item) async
}

final class MockStore: Mock, Store {
    let moxie = Moxie()

    func add(_ item: String) { call(item) }
    func move(_ item: String, to shelf: Int) { call(item, shelf) }
    func get(_ index: Int) -> Item? { call(index) }
    func price(of item: String) -> Int { call(item) }
    func find(_ name: String?) -> Item? { call(name) }
    func apply(_ coupon: Coupon) -> Int { call(coupon) }
    func load(_ id: Int) throws -> Item { try callThrowing(id) }
    func close() throws { try callThrowing() }
    func fetch(_ id: Int) async throws -> Item { try callThrowing(id) }
    func save(_ item: Item) async { call(item) }
}
