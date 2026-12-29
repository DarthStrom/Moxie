// Mirrors the examples in Documentation/5-UpgradingFrom0.2.2.md.

import Moxie
import Testing

protocol List {
    mutating func add(_ item: String)
    func get(_ index: Int) -> String
}

struct OldMockList: Mock, List {
    var moxie = Moxie()

    mutating func add(_ item: String) {
        record(function: "add", wasCalledWith: [item])
    }

    func get(_ index: Int) -> String {
        return value(forFunction: "get") ?? ""
    }
}

struct MockList: Mock, List {
    let moxie = Moxie()

    mutating func add(_ item: String) { call(item) }
    func get(_ index: Int) -> String { call(index) }
}

struct UpgradingExampleTests {

    private func checkNames(_ list: some Mock & List) {
        var list = list

        list.stub(function: "get", return: "first")
        list.add("one")

        #expect(list.get(0) == "first")
        #expect(list.invoked(function: "add"))
        #expect(list.parameters(forFunction: "add")[0] as? String == "one")
    }

    @Test func namesWorkWithBothStyles() {
        checkNames(OldMockList())
        checkNames(MockList())
    }

    @Test func onlyTheOldStyleHasADefaultValue() {
        #expect(OldMockList().get(0) == "")
    }

    @Test func onlyTheNewStyleRecordsEveryCall() {
        let old = OldMockList()
        _ = old.get(0)
        #expect(old.invoked(function: "get") == false)

        let new = MockList()
        when(new.get(0), thenReturn: "first")
        _ = new.get(0)
        #expect(new.invoked(function: "get"))
    }

    @Test func whenAndVerify() throws {
        var list = MockList()
        list.add("one")

        when(list.get(0), thenReturn: "first")
        try verify(list.add("one"))

        #expect(list.get(0) == "first")
    }
}
