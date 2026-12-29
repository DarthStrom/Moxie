# Upgrading from 0.2.2

Your existing mocks and tests should keep working. Nothing is deprecated, and you can move to the new style one function at a time.

## Before you upgrade

- Moxie needs Swift 6.0 or later, and at least macOS 10.15, iOS 13, tvOS 13, or watchOS 6.
- It can only be installed with Swift Package Manager. CocoaPods and Carthage are no longer supported.

## What behaves differently

- **A stub of the wrong type stops the test.** `value(forFunction:)` used to return `nil`, which could hide the mistake.
- **`stub(function:)` with no values removes the function's stubs.** It used to do nothing.
- **Sequences can mix types.** Stubbing several values of different types used to return `nil`.
- **A short name finds more calls.** `get` now also stands for `get(_:)` and any other function called `get`.
- **Generic code doesn't use a mock's own version of a Moxie function.** If a mock defines its own `record`, for example, code that only knows it as a `Mock` calls Moxie's version.
- **`when`, `verify`, and `anything` are new global functions.** They can clash with another mocking library that's imported in the same file.

## Moving a mock to the new style

Here is a mock written for 0.2.2:

```swift
protocol List {
    mutating func add(_ item: String)
    func get(_ index: Int) -> String
}

struct OldMockList: Mock, List {
    var moxie = Moxie()

    mutating func add(_ item: String) {
        record(function: "add", wasCalledWith: [item])
    }

    func get(_ index: Int) -> String {
        return value(forFunction: "get") ?? ""
    }
}
```

Replace `record` and `value` with `call`, or with `callThrowing` in functions that throw:

```swift
struct MockList: Mock, List {
    let moxie = Moxie()

    mutating func add(_ item: String) { call(item) }
    func get(_ index: Int) -> String { call(index) }
}
```

Tests that use names, such as `stub(function: "get", return: "first")` and `invoked(function: "add")`, still work with this mock. Now they can also use `when` and `verify`:

```swift
when(list.get(0), thenReturn: "first")
try verify(list.add("one"))
```

Two things change along with the mock:

- **There is no default value.** The old `get` returned `""` without a stub. The new one stops the test, unless the function returns an optional.
- **Every call is recorded.** The old `get` didn't record anything, because it only used `value`.
