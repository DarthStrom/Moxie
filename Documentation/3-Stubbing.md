# Stubbing

A stub says what a mock returns. Write the call the way that your code will make it. These examples use the mocks from [Creating mocks](2-CreatingMocks.md).

```swift
when(store.price(of: "pie"), thenReturn: 5)

store.price(of: "pie")  // 5
store.price(of: "cake") // nil
```

The call inside `when` isn't recorded, and it must contain exactly one call to a mock.

A stub applies only to the arguments you wrote, because the arguments your code passes probably matter. If several stubs match a call, the most recent one is used. That lets you set a general stub first, and override it in a single test.

## Several values

Each value is returned once, in order. The last one repeats.

```swift
when(store.price(of: "pie"), thenReturn: 5, 6, nil)

store.price(of: "pie") // 5
store.price(of: "pie") // 6
store.price(of: "pie") // nil
store.price(of: "pie") // nil
```

## Errors

```swift
when(try bank.balance(of: 1), thenReturn: 100)
when(try bank.balance(of: 2), thenThrow: BankError.closed)
```

## Async tests

In an `async` test, write `await` before `when`. If the mocked function is `async` too, it needs its own `await`. The compiler tells you if you leave one out.

```swift
await when(store.price(of: "pie"), thenReturn: 5)
await when(try await bank.transfer(50, to: 2), thenThrow: BankError.closed)
```

## Matching any argument

Use `anything()` for an argument that doesn't matter.

```swift
when(store.price(of: anything()), thenReturn: 5)
```

This works for numbers, `String`, `Bool`, `Date`, `URL`, `UUID`, `Data`, optionals, arrays, sets, and dictionaries.

If a function has overloads that differ only by type, `anything()` matches calls to all of them.

### Your own types

Swift needs a real value to pass to the mock, so tell Moxie which one to use. Pick a value that your tests won't use, and add it once in your test target.

```swift
struct Email: Equatable {
    let text: String
}

protocol Mailer {
    func send(_ email: Email, then finish: @escaping (Bool) -> Void) -> Int?
}

extension Email: PlaceholderProviding {
    static var placeholder: Email { Email(text: "placeholder") }
}
```

Closures and protocol types can't do that, so pass a value where you use them.

```swift
when(mailer.send(anything(), then: anything(placeholder: { _ in })), thenReturn: 1)
```

### How arguments are compared

- `Equatable` values are compared with `==`.
- Other objects match only themselves.
- Closures, and structs and enums that aren't `Equatable`, can't be compared. Use `anything(placeholder:)` for them.

If your module uses the main actor by default, your types can only be compared there. If a mock is called from somewhere else, mark the types of its arguments `nonisolated`.

## Computed results

To work out the result from the arguments, stub the function by name with a closure. It's used for any arguments.

```swift
store.stub(function: "price") { arguments in
    let item = arguments[0] as! String
    return item.count
}

store.price(of: "pie")  // 3
store.price(of: "cake") // 4
```

The name can be short, such as `price`, or full, such as `price(of:)`. A short name covers every function with that name.

You can also stub a value or an error by name with `stub(function:return:)` and `stub(function:throw:)`.

## Functions without a stub

A function that returns an optional returns `nil`, and one that returns nothing just returns. Any other function stops the test, because Moxie can't make up a value. The message shows the call and the stubs that the function does have.

Stopping ends the whole test run, not just the current test. Moxie does the same for mistakes such as stubbing a value of the wrong type.

## Starting over

Make a new mock for each test if you can. If you can't, `reset()` removes a mock's stubs and recorded calls.

```swift
store.reset()
```
