import Moxie
import Testing

@Suite struct VerificationMessageTests {
    let store = MockStore()

    /// The message of a failed `verify`, without its first line. That line has the location, which moves around.
    private func message(of verification: () throws -> Void) -> String? {
        verificationError(from: verification).map {
            String($0.description.split(separator: "\n\n", maxSplits: 1)[1])
        }
    }

    @Test func theFirstLineNamesTheFunctionAndTheLine() {
        let line = #line + 1
        let error = verificationError { try verify(store.move("pie", to: 2)) }

        #expect(error?.description.hasPrefix(
            "Unsatisfied verification of `move(_:to:)` at MoxieTests/MessageTests.swift:\(line).\n\n") == true)
    }

    @Test func theWrongArguments() {
        store.move("pie", to: 1)
        store.move("cake", to: 2)

        #expect(message { try verify(store.move("pie", to: 2)) } == """
              Wanted:
                - called with `("pie", 2)`.

              All calls, in order:
                - called with `("pie", 1)`.
                - called with `("cake", 2)`.
            """)
    }

    @Test func neverCalled() {
        #expect(message { try verify(store.add("pie")) } == """
              Wanted:
                - called with `("pie")`.

              But it was never called.
            """)
    }

    @Test func theWrongNumberOfTimes() {
        store.add("pie")

        #expect(message { try verify(store.add("pie"), times: 2) } == """
              Wanted:
                - called with `("pie")` 2 times.

              All calls, in order:
                - called with `("pie")`.
            """)
        #expect(message { try verify(store.add("cake"), times: 1) }?.contains("`(\"cake\")` 1 time.") == true)
    }

    @Test func anythingAndNil() {
        _ = store.find(nil)

        #expect(message { try verify(store.find("pie")) }?.contains("- called with `(nil)`.") == true)
        #expect(message { try verify(store.move(anything(), to: 1)) }?.contains("`(anything(), 1)`") == true)
    }
}

@Suite struct InteractionsTests {
    let store = MockStore()

    @Test func stubsShowTheirArguments() {
        when(store.find("pie"), thenReturn: Item("Pie"), nil)
        when(store.find(anything()), thenReturn: nil)
        when(store.find(nil), thenReturn: nil)
        _ = store.find("cake")

        #expect(store.interactions(withFunction: "find") == """
            This function has 2 stubbings and 1 invocation.

              Stubbings:
              - Return `nil` when called with `(anything())`.
              - Return `nil` when called with `(nil)`.

              Invocations:
              - Called with `["cake"]`.
            """)
    }

    @Test func errorsAndClosures() {
        when(try store.load(1), thenThrow: StoreError.missing)
        #expect(store.interactions(withFunction: "load(_:)") == """
            This function has 1 stubbing and 0 invocations.

              Stubbings:
              - Throw `missing` when called with `(1)`.
            """)

        store.stub(function: "load") { _ in Item("Pie") }
        #expect(store.interactions(withFunction: "load(_:)") == """
            This function has 1 stubbing and 0 invocations.

              Stubbings:
              - Run a closure.
            """)
    }
}
