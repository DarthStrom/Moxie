// Mirrors the example in Documentation/4-VerifyingInvocations.md.

import Moxie
import XCTest

private protocol ExampleProtocol {
    func foo(description: String)
}

private class ExampleClass: ExampleProtocol {
    func foo(description: String) {
        // functionality
    }
}

private class MockExampleClass: ExampleProtocol, Mock {
    var moxie = Moxie()

    func foo(description: String) {
        record(function: "foo", wasCalledWith: [description])
    }
}

class VerifyingInvocationsExampleTests: XCTestCase {

    private let mock = MockExampleClass()

    func testFooWasNotCalled() {
        XCTAssertFalse(mock.invoked(function: "foo"))
    }

    func testFooWasCalled() {
        mock.foo(description: "updated")
        mock.foo(description: "updated")

        XCTAssertTrue(mock.invoked(function: "foo"))
        XCTAssertEqual("updated", mock.parameters(forFunction: "foo")[0] as? String)
    }

    func testFooWasCalledThreeTimes() {
        mock.foo(description: "once")
        mock.foo(description: "twice")
        mock.foo(description: "thrice")

        XCTAssertEqual(3, mock.invocations(forFunction: "foo"))
        XCTAssertEqual("once", mock.parameters(forFunction: "foo")[0] as? String)
        XCTAssertEqual("twice", mock.parameters(forFunction: "foo", invocation: 2)[0] as? String)
        XCTAssertEqual("thrice", mock.parameters(forFunction: "foo", invocation: 3)[0] as? String)
    }
}
