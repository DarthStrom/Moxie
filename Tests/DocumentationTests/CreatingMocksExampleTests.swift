// Mirrors the examples in Documentation/2-CreatingMocks.md.

import Moxie
import XCTest

// MARK: - Inheritance

private class ExampleClass {
    func foo() -> String {
        return "this is an example"
    }
}

private class MockClass: ExampleClass, Mock {
    var moxie = Moxie()

    override func foo() -> String {
        return "this is a different example"
    }
}

// MARK: - Protocol adoption

private protocol ExampleProtocol {
    func foo() -> String
}

private struct ExampleStruct: ExampleProtocol {
    func foo() -> String {
        return "this is an example"
    }
}

private struct MockExampleStruct: ExampleProtocol, Mock {
    var moxie = Moxie()

    func foo() -> String {
        return "this is a different example"
    }
}

class CreatingMocksExampleTests: XCTestCase {

    func testInheritance() {
        let mock: ExampleClass = MockClass()

        XCTAssertEqual("this is a different example", mock.foo())
    }

    func testProtocolAdoption() {
        let mock: ExampleProtocol = MockExampleStruct()

        XCTAssertEqual("this is a different example", mock.foo())
    }
}
