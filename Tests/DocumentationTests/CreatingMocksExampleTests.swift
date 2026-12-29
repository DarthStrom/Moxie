// Uses the mocks in Documentation/2-CreatingMocks.md, which are in Examples.swift.

import Moxie
import Testing
import XCTest

struct CreatingMocksExampleTests {

    @Test func propertiesAndSubscripts() throws {
        let settings = MockSettings()

        when(settings.theme, thenReturn: "dark")
        when(settings["size"], thenReturn: 12)
        settings.theme = "light"

        #expect(settings.theme == "dark")
        #expect(settings["size"] == 12)
        try verify(settings.theme = "light")
    }

    @Test func functionsThatThrow() {
        let door = MockDoor()
        #expect(throws: Never.self) { try door.open() }

        when(try door.open(), thenThrow: LockError.jammed)
        #expect(throws: LockError.jammed) { try door.open() }
    }

    @Test @MainActor func mainActorTypes() throws {
        let screen = MockScreen()
        screen.show("Hello")

        try verify(screen.show("Hello"))
    }

    @Test func actors() async {
        let cache = MockCache()
        await when(await cache.entry(for: "pie"), thenReturn: "5")

        #expect(await cache.entry(for: "pie") == "5")
    }

    @Test func classes() {
        let mock = MockPrinter()
        when(mock.printPage("Hello"), thenReturn: false)

        let printer: Printer = mock
        #expect(printer.printPage("Hello") == false)
    }
}

/// The README says that Moxie works the same way in XCTest.
final class XCTestExampleTests: XCTestCase {
    let store = MockStore()

    func testBuysWhatFitsTheBudget() throws {
        when(store.price(of: "pie"), thenReturn: 5)

        Shopper(store: store).buy("pie", budget: 10)

        try verify(store.order("pie"))
    }
}
