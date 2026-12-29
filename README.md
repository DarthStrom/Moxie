# Moxie
[![CI](https://github.com/DarthStrom/Moxie/actions/workflows/ci.yml/badge.svg?branch=master&event=push)](https://github.com/DarthStrom/Moxie/actions/workflows/ci.yml)
[![Swift versions](https://img.shields.io/endpoint?url=https%3A%2F%2Fswiftpackageindex.com%2Fapi%2Fpackages%2FDarthStrom%2FMoxie%2Fbadge%3Ftype%3Dswift-versions)](https://swiftpackageindex.com/DarthStrom/Moxie)
[![Platforms](https://img.shields.io/endpoint?url=https%3A%2F%2Fswiftpackageindex.com%2Fapi%2Fpackages%2FDarthStrom%2FMoxie%2Fbadge%3Ftype%3Dplatforms)](https://swiftpackageindex.com/DarthStrom/Moxie)
[![License](https://img.shields.io/badge/license-MIT-green.svg?style=flat)](https://github.com/DarthStrom/Moxie/blob/master/LICENSE)

A spunky mocking library for Swift

![Moxie](moxie.jpeg)

Moxie lets you stub and verify by writing the real call. It needs no macros, code generation, or function names in strings, so the compiler checks the calls in your tests.

# Using Moxie

Let's say you're testing a `Shopper`, which depends on a `Store`.

```swift
protocol Store {
    func price(of item: String) -> Int?
    func order(_ item: String)
}

struct Shopper {
    let store: any Store

    func buy(_ item: String, budget: Int) {
        guard let price = store.price(of: item), price <= budget else { return }
        store.order(item)
    }
}
```

Write a mock of the store. Each function passes its arguments to `call`.

```swift
import Moxie

final class MockStore: Mock, Store {
    let moxie = Moxie()

    func price(of item: String) -> Int? { call(item) }
    func order(_ item: String) { call(item) }
}
```

Then use it in your tests. `when` says what the mock returns, and `verify` checks that it was called.

```swift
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
```

Moxie works the same way in XCTest, and with `async` functions, throwing functions, actors, and `@MainActor` types.

# Documentation
1. [Installation](Documentation/1-Installation.md)
2. [Creating Mocks](Documentation/2-CreatingMocks.md)
3. [Stubbing](Documentation/3-Stubbing.md)
4. [Verifying Invocations](Documentation/4-VerifyingInvocations.md)
5. [Upgrading from 0.2.2](Documentation/5-UpgradingFrom0.2.2.md)

# Credits

Moxie's API and much of its philosophy come from [testdouble.js](https://github.com/testdouble/testdouble.js), by Test Double.
