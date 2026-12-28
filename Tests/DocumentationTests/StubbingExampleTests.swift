// Mirrors the example in Documentation/3-Stubbing.md.

import Moxie
import XCTest

private protocol ExampleProtocol {
    func foo() -> String
}

private class ExampleClass: ExampleProtocol {
    func foo() -> String {
        return "this is an example"
    }
}

private class MockExampleClass: ExampleProtocol, Mock {
    var moxie = Moxie()

    func foo() -> String {
        return value(forFunction: "foo") ?? ""
    }
}

class StubbingExampleTests: XCTestCase {

    private let mock = MockExampleClass()

    func testItWorks() {
        mock.stub(function: "foo", return: "this is a different example")

        XCTAssertEqual("this is a different example", mock.foo())
    }
}
