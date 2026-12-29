// Mirrors the example in README.md.

import Moxie
import Testing

struct ShopperTests {
    let store = MockStore()

    @Test func buysWhatFitsTheBudget() throws {
        when(store.price(of: "pie"), thenReturn: 5)

        Shopper(store: store).buy("pie", budget: 10)

        try verify(store.order("pie"))
    }

    @Test func skipsWhatCostsTooMuch() throws {
        when(store.price(of: "pie"), thenReturn: 50)

        Shopper(store: store).buy("pie", budget: 10)

        try verify(store.order(anything()), times: 0)
    }
}
