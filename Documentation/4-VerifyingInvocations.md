# Verifying invocations

`verify` checks that your code called a mock. Write the call that you expect, the same way as in [`when`](3-Stubbing.md). These examples use the mocks from [Creating mocks](2-CreatingMocks.md).

```swift
when(store.price(of: "pie"), thenReturn: 5)

Shopper(store: store).buy("pie", budget: 10)

try verify(store.order("pie"))
```

The call inside `verify` isn't recorded. Arguments are compared as they are when stubbing, and `anything()` works here too.

## How many times

By default, the call must have been made at least once. Use `times` for an exact number.

```swift
try verify(store.order("pie"), times: 2)
try verify(store.order("cake"), times: 0)
```

## Async tests

As with `when`, write `await` before `verify`, and before the call if the mocked function is `async`.

```swift
try await verify(store.order("pie"))
try await verify(await bank.transfer(50, to: 2))
```

## When it fails

`verify` throws an error that lists what was called instead:

```
Unsatisfied verification of `order(_:)` at MyAppTests/ShopperTests.swift:14.

  Wanted:
    - called with `("pie")`.

  All calls, in order:
    - called with `("cake")`.
```

XCTest may highlight a line inside Moxie, so look for your own file and line in the message.

## Verify sparingly

Only verify calls that are made for their side effects, such as saving or sending something.

If you stubbed a call and the test needs its result to pass, don't verify it as well. The test already fails if the call isn't made. The first example stubs `price(of:)` and verifies `order(_:)`, and does neither to both.

## Looking at the calls yourself

These find calls by name, for when `verify` doesn't fit:

```swift
store.invoked(function: "order")                       // true
store.invocations(forFunction: "order")                // 2
store.parameters(forFunction: "order")                 // ["pie"]
store.parameters(forFunction: "order", invocation: 2)  // ["cake"]
```

For example, `parameters` can get hold of a closure that your code passed to a mock, so that the test can call it.

```swift
let finish = mailer.parameters(forFunction: "send")[1] as? (Bool) -> Void
finish?(true)
```

## Debugging

`interactions` describes a function's stubs and calls.

```swift
print(store.interactions(withFunction: "price"))
```

```
This function has 1 stubbing and 1 invocation.

  Stubbings:
  - Return `5` when called with `("pie")`.

  Invocations:
  - Called with `["cake"]`.
```
