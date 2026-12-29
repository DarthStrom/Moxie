// Mirrors the examples in Documentation/3-Stubbing.md.

import Moxie
import Testing

struct StubbingExampleTests {
    let store = MockStore()
    let bank = MockBank()
    let mailer = MockMailer()

    @Test func oneValue() {
        when(store.price(of: "pie"), thenReturn: 5)

        #expect(store.price(of: "pie") == 5)
        #expect(store.price(of: "cake") == nil)
    }

    @Test func severalValues() {
        when(store.price(of: "pie"), thenReturn: 5, 6, nil)

        #expect(store.price(of: "pie") == 5)
        #expect(store.price(of: "pie") == 6)
        #expect(store.price(of: "pie") == nil)
        #expect(store.price(of: "pie") == nil)
    }

    @Test func errors() throws {
        when(try bank.balance(of: 1), thenReturn: 100)
        when(try bank.balance(of: 2), thenThrow: BankError.closed)

        #expect(try bank.balance(of: 1) == 100)
        #expect(throws: BankError.closed) { try bank.balance(of: 2) }
    }

    @Test func asyncTests() async {
        await when(store.price(of: "pie"), thenReturn: 5)
        await when(try await bank.transfer(50, to: 2), thenThrow: BankError.closed)

        #expect(store.price(of: "pie") == 5)
        await #expect(throws: BankError.closed) { try await bank.transfer(50, to: 2) }
    }

    @Test func matchingAnyArgument() {
        when(store.price(of: anything()), thenReturn: 5)
        #expect(store.price(of: "cake") == 5)

        when(mailer.send(anything(), then: anything(placeholder: { _ in })), thenReturn: 1)
        #expect(mailer.send(Email(text: "Hello"), then: { print($0) }) == 1)
    }

    @Test func computedResults() {
        store.stub(function: "price") { arguments in
            let item = arguments[0] as! String
            return item.count
        }

        #expect(store.price(of: "pie") == 3)
        #expect(store.price(of: "cake") == 4)
    }

    @Test func startingOver() {
        when(store.price(of: "pie"), thenReturn: 5)
        store.reset()

        #expect(store.price(of: "pie") == nil)
    }
}
