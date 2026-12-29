// Mirrors the examples in Documentation/4-VerifyingInvocations.md.

import Moxie
import Testing

struct VerifyingInvocationsExampleTests {
    let store = MockStore()
    let bank = MockBank()
    let mailer = MockMailer()

    @Test func theCallWasMade() throws {
        when(store.price(of: "pie"), thenReturn: 5)

        Shopper(store: store).buy("pie", budget: 10)

        try verify(store.order("pie"))
    }

    @Test func howManyTimes() throws {
        store.order("pie")
        store.order("pie")

        try verify(store.order("pie"), times: 2)
        try verify(store.order("cake"), times: 0)
    }

    @Test func asyncTests() async throws {
        store.order("pie")
        try await bank.transfer(50, to: 2)

        try await verify(store.order("pie"))
        try await verify(await bank.transfer(50, to: 2))
    }

    @Test func whenItFails() {
        store.order("cake")

        #expect {
            try verify(store.order("pie"))
        } throws: { error in
            let message = "\(error)"
            return message.hasPrefix("Unsatisfied verification of `order(_:)` at DocumentationTests/")
                && message.hasSuffix("""
                      Wanted:
                        - called with `("pie")`.

                      All calls, in order:
                        - called with `("cake")`.
                    """)
        }
    }

    @Test func lookingAtTheCallsYourself() {
        store.order("pie")
        store.order("cake")

        #expect(store.invoked(function: "order") == true)
        #expect(store.invocations(forFunction: "order") == 2)
        #expect(store.parameters(forFunction: "order") as? [String] == ["pie"])
        #expect(store.parameters(forFunction: "order", invocation: 2) as? [String] == ["cake"])
    }

    @Test func gettingHoldOfAClosure() {
        var isFinished = false
        _ = mailer.send(Email(text: "Hello"), then: { isFinished = $0 })

        let finish = mailer.parameters(forFunction: "send")[1] as? (Bool) -> Void
        finish?(true)

        #expect(isFinished)
    }

    @Test func debugging() {
        when(store.price(of: "pie"), thenReturn: 5)
        _ = store.price(of: "cake")

        #expect(store.interactions(withFunction: "price") == """
            This function has 1 stubbing and 1 invocation.

              Stubbings:
              - Return `5` when called with `("pie")`.

              Invocations:
              - Called with `["cake"]`.
            """)
    }
}
