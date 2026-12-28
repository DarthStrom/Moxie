// Mirrors the example in README.md.

import Moxie
import XCTest

private protocol List {
    mutating func add(_ item: String)
    mutating func clear()

    func get(_ index: Int) -> String?
}

private struct MockList: Mock, List {
    var moxie = Moxie()

    mutating func add(_ item: String) {
        record(function: "add", wasCalledWith: [item])
    }

    mutating func clear() {
        record(function: "clear")
    }

    func get(_ index: Int) -> String? {
        return value(forFunction: "get")
    }
}

class ReadmeExampleTests: XCTestCase {

    func testList() {

        var mockList = MockList()

        // verifying invocations
        mockList.add("one")
        mockList.clear()

        XCTAssertTrue(mockList.invoked(function: "add"))
        XCTAssertEqual("one", mockList.parameters(forFunction: "add")[0] as? String)
        XCTAssertTrue(mockList.invoked(function: "clear"))

        // stubbing
        mockList.stub(function: "get", return: "first")

        XCTAssertEqual("first", mockList.get(0))
    }
}
