import Moxie
import Testing

private protocol List {
    var title: String { get set }
    subscript(_ index: Int) -> String? { get set }
    mutating func add(_ item: String)
    func get(_ index: Int) -> String?
}

private struct MockListStruct: Mock, List {
    let moxie = Moxie()

    var title: String {
        get { call() }
        set { call(newValue) }
    }
    subscript(_ index: Int) -> String? {
        get { call(index) }
        set { call(index, newValue) }
    }
    mutating func add(_ item: String) { call(item) }
    func get(_ index: Int) -> String? { call(index) }
}

private class MockListClass: Mock, List {
    var moxie = Moxie()

    var title: String {
        get { call() }
        set { call(newValue) }
    }
    subscript(_ index: Int) -> String? {
        get { call(index) }
        set { call(index, newValue) }
    }
    func add(_ item: String) { call(item) }
    func get(_ index: Int) -> String? { call(index) }
}

private actor MockActor: Mock {
    let moxie = Moxie()

    func get(_ index: Int) -> Item { call(index) }
    func add(_ item: String) { call(item) }
}

@MainActor private protocol Screen {
    func show(_ text: String)
    func title(_ index: Int) -> String
    func load(_ index: Int) async throws -> Item
}

@MainActor private final class MockScreen: Mock, Screen {
    let moxie = Moxie()

    func show(_ text: String) { call(text) }
    func title(_ index: Int) -> String { call(index) }
    func load(_ index: Int) async throws -> Item { try callThrowing(index) }
}

@Suite struct MockKindsTests {

    private func checkList(_ list: some Mock & List) throws {
        var list = list

        when(list.get(1), thenReturn: "pie")
        #expect(list.get(1) == "pie")

        list.add("cake")
        try verify(list.add("cake"), times: 1)

        when(list.title, thenReturn: "Groceries")
        list.title = "Food"
        #expect(list.title == "Groceries")
        try verify(list.title = "Food", times: 1)
        try verify(list.title, times: 1)

        when(list[2], thenReturn: "tea")
        list[2] = "milk"
        #expect(list[2] == "tea")
        try verify(list[2] = "milk", times: 1)
    }

    @Test func structs() throws {
        try checkList(MockListStruct())
    }

    @Test func classes() throws {
        try checkList(MockListClass())
    }

    @Test func actors() async throws {
        let mock = MockActor()

        await when(await mock.get(1), thenReturn: Item("Pie"))
        #expect(await mock.get(1) == Item("Pie"))

        await mock.add("cake")
        try await verify(await mock.add("cake"), times: 1)
    }

    @Test @MainActor func mainActorClasses() async throws {
        let mock = MockScreen()

        await when(mock.title(1), thenReturn: "Home")
        #expect(mock.title(1) == "Home")

        await when(try await mock.load(1), thenReturn: Item("Pie"))
        #expect(try await mock.load(1) == Item("Pie"))

        mock.show("Hello")
        try await verify(mock.show("Hello"), times: 1)
    }

    @Test @MainActor func mainActorClassesInASyncTest() throws {
        let mock = MockScreen()

        when(mock.title(1), thenReturn: "Home")
        #expect(mock.title(1) == "Home")

        mock.show("Hello")
        try verify(mock.show("Hello"), times: 1)
    }
}
