import Moxie
import XCTest

final class XCTestTests: XCTestCase {

    // A property, to check that `when` and `verify` don't need `self.` in a test class.
    let store = MockStore()

    func testSync() throws {
        when(store.get(1), thenReturn: Item("Pie"))
        when(try store.load(2), thenThrow: StoreError.missing)

        XCTAssertEqual(store.get(1), Item("Pie"))
        XCTAssertThrowsError(try store.load(2))

        store.add("pie")
        try verify(store.add("pie"), times: 1)
    }

    func testAsync() async throws {
        await when(try await store.fetch(1), thenReturn: Item("Pie"))
        let item = try await store.fetch(1)
        XCTAssertEqual(item, Item("Pie"))

        await store.save(item)
        try await verify(await store.save(Item("Pie")), times: 1)
    }
}
