import Moxie
import Testing

private protocol Animal: Sendable {}
private struct Cat: Animal, Equatable {}
private struct Dog: Animal, Equatable {}

private final class MockShelter: Mock {
    let moxie = Moxie()

    var name: String {
        get { call() }
        set { call(newValue) }
    }

    func adopt() -> any Animal { call() }
    func adoptByValue() -> (any Animal)? { value(forFunction: "adoptByValue") }
    func say(_ text: String) -> String { call(text) }
    func say(to name: String) -> String { call(name) }
}

@Suite struct StubByNameTests {
    let store = MockStore()
    private let shelter = MockShelter()

    @Test("#24: a function can be stubbed to throw")
    func throwingAnError() throws {
        store.stub(function: "load", throw: StoreError.missing)
        #expect(throws: StoreError.missing) { try store.load(1) }

        store.stub(function: "load", return: Item("Pie"))
        #expect(try store.load(1) == Item("Pie"))
    }

    @Test("#26: a sequence can hold values of different custom types")
    func sequencesOfCustomTypes() {
        shelter.stub(function: "adopt", return: Cat(), Dog())
        #expect(shelter.adopt() is Cat)
        #expect(shelter.adopt() is Dog)
        #expect(shelter.adopt() is Dog)

        shelter.stub(function: "adoptByValue", return: Cat(), nil, Dog())
        #expect(shelter.adoptByValue() is Cat)
        #expect(shelter.adoptByValue() == nil)
        #expect(shelter.adoptByValue() is Dog)
    }

    @Test func nilCanBeStubbed() {
        when(store.get(anything()), thenReturn: Item("Pie"))
        store.stub(function: "get", return: nil)

        #expect(store.get(1) == nil)
    }

    @Test func closuresReceiveTheArguments() throws {
        store.stub(function: "price") { arguments in (arguments[0] as! String).count }
        #expect(store.price(of: "pie") == 3)
        #expect(store.price(of: "cake") == 4)

        store.stub(function: "load") { _ in throw StoreError.closed }
        #expect(throws: StoreError.closed) { try store.load(1) }

        var saved: [Any?] = []
        store.stub(function: "add") { arguments in
            saved += arguments
            return "ignored, because `add` returns nothing"
        }
        store.add("pie")
        #expect(saved.first as? String == "pie")
    }

    @Test func closuresCanUseTheSameMock() {
        when(store.get(2), thenReturn: Item("Two"))
        store.stub(function: "find") { [store] _ in
            store.add("found")
            store.stub(function: "price", return: 5)
            return Item("Pie")
        }

        #expect(store.find("pie") == Item("Pie"))
        #expect(store.invocations(forFunction: "add") == 1)
        #expect(store.price(of: "pie") == 5)
    }

    @Test func noValuesRemovesTheStubs() {
        when(store.get(1), thenReturn: Item("Pie"))
        store.stub(function: "get", return: Item("Cake"))
        store.stub(function: "get")

        #expect(store.get(1) == nil)

        store.moxie.stub(function: "get", return: [Item("Pie")])
        store.moxie.stub(function: "get", return: [Item]())

        #expect(store.get(1) == nil)
    }

    @Test func resetRemovesStubsAndCalls() {
        when(store.get(1), thenReturn: Item("Pie"))
        store.add("pie")
        store.reset()

        #expect(store.get(1) == nil)
        #expect(store.invocations(forFunction: "add") == 0)

        store.moxie.reset()
        #expect(store.invocations(forFunction: "get") == 0)
    }

    @Test func fullNamesTellFunctionsApart() {
        shelter.stub(function: "say", return: "either")
        shelter.stub(function: "say(to:)", return: "to")

        #expect(shelter.say("hello") == "either")
        #expect(shelter.say(to: "Ann") == "to")

        #expect(shelter.invocations(forFunction: "say") == 2)
        #expect(shelter.invocations(forFunction: "say(_:)") == 1)
        #expect(shelter.parameters(forFunction: "say(to:)")[0] as? String == "Ann")
        #expect(shelter.invoked(function: "sa") == false)
    }

    @Test func aStubbedGetterDoesNotAffectTheSetter() {
        shelter.stub(function: "name", return: "First", "Second")

        shelter.name = "Third"

        #expect(shelter.name == "First")
        #expect(shelter.name == "Second")
        #expect(shelter.parameters(forFunction: "name")[0] as? String == "Third")
    }

    @Test func theLastStubWinsHoweverItWasMade() {
        when(store.price(of: "pie"), thenReturn: 1)
        store.stub(function: "price", return: 2)
        #expect(store.price(of: "pie") == 2)

        when(store.price(of: "pie"), thenReturn: 3)
        #expect(store.price(of: "pie") == 3)
        #expect(store.price(of: "cake") == 2)
    }

    @Test func valuesReleasedByTheMockCanUseIt() {
        final class Session {
            let store: MockStore
            init(_ store: MockStore) { self.store = store }
            deinit { store.add("session ended") }
        }

        store.record(function: "start", wasCalledWith: [Session(store)])
        store.reset()
        #expect(store.invocations(forFunction: "add") == 1)

        store.stub(function: "start", return: Session(store))
        store.stub(function: "start")
        #expect(store.invocations(forFunction: "add") == 2)
    }
}
