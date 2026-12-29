import Moxie
import Testing

@Suite struct WhenTests {
    let store = MockStore()

    @Test("#25: a stub applies only to the arguments it was given")
    func stubsDependOnArguments() {
        when(store.price(of: "pie"), thenReturn: 5)
        when(store.price(of: "cake"), thenReturn: 8)

        #expect(store.price(of: "pie") == 5)
        #expect(store.price(of: "cake") == 8)
    }

    @Test func otherArgumentsReturnNil() {
        when(store.get(1), thenReturn: Item("Pie"))

        #expect(store.get(2) == nil)
    }

    @Test func severalValuesAreReturnedInOrderAndTheLastRepeats() {
        when(store.price(of: "pie"), thenReturn: 1, 2, 3)

        #expect((1...5).map { _ in store.price(of: "pie") } == [1, 2, 3, 3, 3])
    }

    @Test func sequencesCanContainNil() {
        when(store.get(1), thenReturn: Item("Pie"), nil, Item("Cake"))

        #expect((1...3).map { _ in store.get(1) } == [Item("Pie"), nil, Item("Cake")])
    }

    @Test func theLastMatchingStubWins() {
        when(store.get(anything()), thenReturn: Item("Anything"))
        when(store.get(1), thenReturn: Item("One"))

        #expect(store.get(1) == Item("One"))
        #expect(store.get(2) == Item("Anything"))

        when(store.get(anything()), thenReturn: Item("Replaced"))

        #expect(store.get(1) == Item("Replaced"))
    }

    @Test func nilArgumentsMatchOnlyNil() {
        when(store.find(nil), thenReturn: Item("None"))

        #expect(store.find(nil) == Item("None"))
        #expect(store.find("pie") == nil)
    }

    @Test func throwingFunctionsCanReturnOrThrow() throws {
        when(try store.load(1), thenReturn: Item("Pie"))
        when(try store.load(2), thenThrow: StoreError.missing)

        #expect(try store.load(1) == Item("Pie"))
        #expect(throws: StoreError.missing) { try store.load(2) }
    }

    @Test func functionsThatReturnNothingCanThrow() {
        when(try store.close(), thenThrow: StoreError.closed)
        #expect(throws: StoreError.closed) { try store.close() }

        when(try store.close(), thenReturn: ())
        #expect(throws: Never.self) { try store.close() }
    }

    @Test func functionsCanReturnAny() throws {
        final class MockBag: Mock {
            let moxie = Moxie()

            func find(_ index: Int) -> Any? { call(index) }
            func load(_ index: Int) throws -> Any { try callThrowing(index) }
        }
        let bag = MockBag()

        #expect(bag.find(1) == nil)
        when(bag.find(1), thenReturn: "pie")
        #expect(bag.find(1) as? String == "pie")

        when(try bag.load(1), thenReturn: 5)
        #expect(try bag.load(1) as? Int == 5)
    }

    @Test func theCallInsideWhenLeavesNoTrace() {
        when(store.price(of: "pie"), thenReturn: 1, 2)
        when(store.price(of: "cake"), thenReturn: 9)

        #expect(store.invocations(forFunction: "price") == 0)
        #expect(store.price(of: "pie") == 1)
    }
}
