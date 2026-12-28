// Examples from the testdouble.js documentation, translated to Moxie. They keep Moxie close to the library that
// inspired it: if a change breaks the resemblance, it should break a test here.
//
// testdouble.js is Copyright (c) 2015 Test Double, LLC, and available under the MIT License.
// The examples are from version 4.1.0:
// - Stubbing:  https://github.com/testdouble/testdouble.js/blob/bb5d5ade0e8579ff275c0495fd61118798226b34/docs/5-stubbing-results.md
// - Verifying: https://github.com/testdouble/testdouble.js/blob/bb5d5ade0e8579ff275c0495fd61118798226b34/docs/6-verifying-invocations.md
// - Debugging: https://github.com/testdouble/testdouble.js/blob/bb5d5ade0e8579ff275c0495fd61118798226b34/docs/9-debugging.md

import Moxie
import Testing

private struct NameTaken: Error {}

private struct Student: Equatable {
    var name: String
    var age: Int
}

private final class Duck: Mock {
    let moxie = Moxie()

    func quack() -> String? { call() }
    func quack(_ sound: String) -> String? { call(sound) }
    func quack(_ sound: String, _ count: Int) -> String? { call(sound, count) }
    func randomSound() -> String { call() }
    func bark(_ sound: String) -> String? { call(sound) }
    func save(_ name: String) throws { try callThrowing(name) }
    func fetch(_ path: String) async throws -> String { try callThrowing(path) }
    func enroll(_ student: Student) { call(student) }
    func someFunction(_ number: Int) -> Int? { call(number) }
}

@Suite("Stubbing examples from testdouble.js") struct StubbingExamples {
    private let duck = Duck()

    @Test("No-argument stubbings") func noArguments() {
        when(duck.quack(), thenReturn: "some return value")

        #expect(duck.quack() == "some return value")
        #expect(duck.quack("anything else at all") == nil)
    }

    @Test("n-argument stubbings") func severalArguments() {
        when(duck.quack("soft"), thenReturn: "quack")
        when(duck.quack("soft", 2), thenReturn: "quack quack")

        #expect(duck.quack("soft") == "quack")
        #expect(duck.quack("soft", 2) == "quack quack")
    }

    @Test("Stubbing sequential return values") func sequentialValues() {
        when(duck.randomSound(), thenReturn: "quack", "honk", "moo")

        #expect(duck.randomSound() == "quack")
        #expect(duck.randomSound() == "honk")
        #expect(duck.randomSound() == "moo")
        #expect(duck.randomSound() == "moo")
    }

    @Test("Stubbing rules are last-in-wins") func lastInWins() {
        when(duck.bark(anything()), thenReturn: "generic")
        when(duck.bark("loud"), thenReturn: "specific")

        #expect(duck.bark("loud") == "specific")
        #expect(duck.bark("soft") == "generic")
    }

    @Test("anything()") func matchingAnything() {
        when(duck.bark(anything()), thenReturn: "woof")

        #expect(duck.bark("1") == "woof")
        #expect(duck.bark("lol") == "woof")
    }

    @Test("Stub exceptions with thenThrow") func throwing() {
        when(try duck.save("bob"), thenThrow: NameTaken())

        #expect(throws: NameTaken.self) { try duck.save("bob") }
        #expect(throws: Never.self) { try duck.save("jane") }
    }

    @Test("Stub promises with thenResolve and thenReject") func promises() async throws {
        await when(try await duck.fetch("/user"), thenReturn: "Jane")
        await when(try await duck.fetch("/nobody"), thenThrow: NameTaken())

        #expect(try await duck.fetch("/user") == "Jane")
        await #expect(throws: NameTaken.self) { try await duck.fetch("/nobody") }
    }
}

@Suite("Verifying examples from testdouble.js") struct VerifyingExamples {
    private let duck = Duck()

    @Test("td.verify()") func basics() throws {
        _ = duck.quack("QUACK")

        try verify(duck.quack("QUACK"))

        let error = verificationError { try verify(duck.quack("MOO")) }
        #expect(error?.description.contains(#"""
              Wanted:
                - called with `("MOO")`.

              All calls, in order:
                - called with `("QUACK")`.
            """#) == true)
    }

    @Test("Arguments") func arguments() throws {
        duck.enroll(Student(name: "Joe", age: 22))

        try verify(duck.enroll(Student(name: "Joe", age: 22)))
        #expect(throws: VerificationError.self) { try verify(duck.enroll(Student(name: "Joe", age: 23))) }
    }

    @Test("anything()") func matchingAnything() throws {
        _ = duck.bark("woof")

        try verify(duck.bark("woof"))
        try verify(duck.bark(anything()))
    }

    @Test("times") func times() throws {
        try duck.save("thing")
        try duck.save("thing")

        try verify(try duck.save("thing"))
        #expect(throws: VerificationError.self) { try verify(try duck.save("thing"), times: 1) }
    }

    @Test("Never, ever call something") func never() throws {
        try verify(duck.bark(anything()), times: 0)
    }

    @Test("Multi-phase assertions with argument captors") func captors() {
        final class Fetcher: Mock {
            let moxie = Moxie()

            func fetch(_ path: String, then handle: @escaping (String) -> Void) { call(path, handle) }
        }
        let fetcher = Fetcher()
        fetcher.fetch("/comments") { response in self.duck.enroll(Student(name: response, age: 0)) }

        let handle = fetcher.parameters(forFunction: "fetch")[1] as? (String) -> Void
        handle?("PANTS")

        #expect(throws: Never.self) { try verify(duck.enroll(Student(name: "PANTS", age: 0))) }
    }
}

@Suite("Debugging examples from testdouble.js") struct DebuggingExamples {
    private let duck = Duck()

    @Test("td.explain()") func explain() {
        #expect(duck.interactions(withFunction: "someFunction")
            == "This function has 0 stubbings and 0 invocations.")

        when(duck.someFunction(5), thenReturn: 10)
        _ = duck.someFunction(7)

        #expect(duck.interactions(withFunction: "someFunction") == """
            This function has 1 stubbing and 1 invocation.

              Stubbings:
              - Return `10` when called with `(5)`.

              Invocations:
              - Called with `["7"]`.
            """)
    }
}
