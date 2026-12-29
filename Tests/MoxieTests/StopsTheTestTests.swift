import Moxie
import Testing

// Exit tests need Swift 6.2.
#if compiler(>=6.2)

private final class MockMachine: Mock, Sendable {
    let moxie = Moxie()

    func start() -> Any { call() }
    func apply(_ coupon: Coupon) { call(coupon) }
    func coupon(_ id: Int) -> Coupon { call(id) }
    func turn(_ first: Direction, _ second: Direction) { call(first, second) }
    func pack(_ item: Item) { call(item.name) }
    func process(_ order: Order) -> String? { call(order) }

    func oldStyleGet() -> Int? { value(forFunction: "oldStyleGet") }
    func oldStyleAdd() { record(function: "oldStyleAdd") }
    func notMocked() {}
}

/// Can only be compared on the main actor, like every type in a module that uses it by default.
private struct Order: Sendable {
    let id: Int
}

extension Order: @MainActor Equatable {}

private enum Direction { case up, down }

extension Direction: PlaceholderProviding {
    static var placeholder: Direction { .up }
}

/// Every row of the "stops the test" kind: each test runs in its own process, and checks what that process printed.
@Suite struct StopsTheTestTests {

    /// Checks that the process failed with a message from Moxie that contains each of `fragments`.
    private func expect(
        _ result: ExitTest.Result?, printed fragments: String..., pointingHere: Bool = false,
        sourceLocation: Testing.SourceLocation = #_sourceLocation
    ) {
        let output = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
        #expect(output.contains("Fatal error: Moxie: "), sourceLocation: sourceLocation)
        for fragment in fragments {
            #expect(output.contains(fragment), sourceLocation: sourceLocation)
        }
        if pointingHere {
            #expect(output.contains("MoxieTests/StopsTheTestTests.swift:"), sourceLocation: sourceLocation)
        }
    }

    // MARK: No matching stub

    @Test func aFunctionWithoutAStub() async {
        let result = await #expect(processExitsWith: .failure, observing: [\.standardErrorContent]) {
            _ = MockStore().price(of: "pie")
        }
        expect(result, printed: #"`price(of:)` was called with `("pie")`, but has no stub"#, "0 stubbings and 1 invocation")
    }

    @Test func aFunctionStubbedForOtherArguments() async {
        let result = await #expect(processExitsWith: .failure, observing: [\.standardErrorContent]) {
            let store = MockStore()
            when(store.price(of: "pie"), thenReturn: 5)
            _ = store.price(of: "cake")
        }
        expect(result, printed: #"called with `("cake")`"#, #"Return `5` when called with `("pie")`"#)
    }

    @Test func aThrowingFunctionWithoutAStub() async {
        let result = await #expect(processExitsWith: .failure, observing: [\.standardErrorContent]) {
            _ = try? MockStore().load(1)
        }
        expect(result, printed: "`load(_:)` was called with `(1)`, but has no stub")
    }

    @Test func aFunctionThatReturnsAny() async {
        let result = await #expect(processExitsWith: .failure, observing: [\.standardErrorContent]) {
            _ = MockMachine().start()
        }
        expect(result, printed: "`start()` was called with `()`, but has no stub")
    }

    // MARK: Wrong stubs

    @Test func theWrongTypeInWhen() async {
        let result = await #expect(processExitsWith: .failure, observing: [\.standardErrorContent]) {
            when(MockStore().price(of: "pie") as Any, thenReturn: 5, "six")
        }
        expect(result, printed: #"`price(of:)` returns `Int`, but was stubbed with `"six"`, which is a `String`"#,
               pointingHere: true)
    }

    @Test func nilInWhenForAFunctionThatCannotReturnIt() async {
        let result = await #expect(processExitsWith: .failure, observing: [\.standardErrorContent]) {
            when(MockStore().price(of: "pie"), thenReturn: nil)
        }
        expect(result, printed: "returns `Int`, but was stubbed with `nil`", pointingHere: true)
    }

    @Test func theWrongTypeByName() async {
        let result = await #expect(processExitsWith: .failure, observing: [\.standardErrorContent]) {
            let store = MockStore()
            store.stub(function: "get", return: "pie")
            _ = store.get(1)
        }
        expect(result, printed: #"stubbed with `"pie"`, which is a `String`"#, "`get(_:)` returns `Optional<Item>`")
    }

    @Test func theWrongTypeForValue() async {
        let result = await #expect(processExitsWith: .failure, observing: [\.standardErrorContent]) {
            let machine = MockMachine()
            machine.stub(function: "oldStyleGet", return: "five")
            _ = machine.oldStyleGet()
        }
        expect(result, printed: "`oldStyleGet` returns `Int`", "which is a `String`")
    }

    @Test func anErrorOrClosureForValue() async {
        let result = await #expect(processExitsWith: .failure, observing: [\.standardErrorContent]) {
            let machine = MockMachine()
            machine.stub(function: "oldStyleGet") { _ in 5 }
            _ = machine.oldStyleGet()
        }
        expect(result, printed: "`value(forFunction:)` can't use")
    }

    @Test func anErrorInWhenForAFunctionThatCannotThrow() async {
        let result = await #expect(processExitsWith: .failure, observing: [\.standardErrorContent]) {
            when(MockStore().get(1), thenThrow: StoreError.missing)
        }
        expect(result, printed: "`get(_:)` was stubbed to throw", "StoreError.missing", "it can't throw", pointingHere: true)
    }

    @Test func anErrorByNameForAFunctionThatCannotThrow() async {
        let result = await #expect(processExitsWith: .failure, observing: [\.standardErrorContent]) {
            let store = MockStore()
            store.stub(function: "add", throw: StoreError.closed)
            store.add("pie")
        }
        expect(result, printed: "`add(_:)` was stubbed to throw", "it can't throw")
    }

    // MARK: Mistakes inside when and verify

    @Test func noMockCall() async {
        let result = await #expect(processExitsWith: .failure, observing: [\.standardErrorContent]) {
            try verify(MockMachine().notMocked())
        }
        expect(result, printed: "there is no mock call inside", pointingHere: true)
    }

    @Test func moreThanOneMockCall() async {
        let result = await #expect(processExitsWith: .failure, observing: [\.standardErrorContent]) {
            let store = MockStore()
            when(store.price(of: "id"), thenReturn: 1)
            try verify(store.get(store.price(of: "id")))
        }
        expect(result, printed: "more than one mock call", "`price(of:)`, `get(_:)`", pointingHere: true)
    }

    @Test func anotherMockCallInsideWhen() async {
        let result = await #expect(processExitsWith: .failure, observing: [\.standardErrorContent]) {
            let store = MockStore()
            when(store.get(store.price(of: "id")), thenReturn: Item("Pie"))
        }
        expect(result, printed: "`price(of:)` returns `Int`", "call it before `when`", pointingHere: true)
    }

    @Test func functionsThatUseRecordOrValue() async {
        let recording = await #expect(processExitsWith: .failure, observing: [\.standardErrorContent]) {
            try verify(MockMachine().oldStyleAdd())
        }
        expect(recording, printed: "`oldStyleAdd` uses `record` or `value`", pointingHere: true)

        let value = await #expect(processExitsWith: .failure, observing: [\.standardErrorContent]) {
            when(MockMachine().oldStyleGet(), thenReturn: 5)
        }
        expect(value, printed: "`oldStyleGet` uses `record` or `value`", pointingHere: true)
    }

    @Test func verifyingAFunctionThatHasNothingToReturn() async {
        let result = await #expect(processExitsWith: .failure, observing: [\.standardErrorContent]) {
            try verify(MockMachine().coupon(1), times: 0)
        }
        expect(result, printed: "returns `Coupon` and has no stub", #"`invocations(forFunction: "coupon(_:)")`"#,
               pointingHere: true)
    }

    @Test func argumentsThatCannotBeCompared() async {
        let result = await #expect(processExitsWith: .failure, observing: [\.standardErrorContent]) {
            when(MockMachine().apply(Coupon(percent: 5)), thenReturn: ())
        }
        expect(result, printed: "can't compare arguments of type `Coupon`", "`anything(placeholder:)`", pointingHere: true)
    }

    @Test func argumentsThatCannotBeComparedOnThisActor() async {
        let result = await #expect(processExitsWith: .failure, observing: [\.standardErrorContent]) { @MainActor in
            let machine = MockMachine()
            await when(machine.process(Order(id: 1)), thenReturn: "done")
            guard machine.process(Order(id: 1)) == "done" else { return }

            _ = await Task.detached { machine.process(Order(id: 1)) }.value
        }
        expect(result, printed: "can't compare arguments of type `Order`", "mark the type `nonisolated`")
    }

    // MARK: Mistakes with anything()

    @Test func anythingOutsideWhenAndVerify() async {
        let result = await #expect(processExitsWith: .failure, observing: [\.standardErrorContent]) {
            MockStore().add(anything())
        }
        expect(result, printed: "`anything()` only works in a call inside `when` or `verify`", pointingHere: true)
    }

    @Test func anythingWithTheSameValueAsAnotherArgument() async {
        let result = await #expect(processExitsWith: .failure, observing: [\.standardErrorContent]) {
            try verify(MockMachine().turn(.up, anything()))
        }
        expect(result, printed: "can't tell which argument of `turn(_:_:)` is `anything()`", pointingHere: true)
    }

    @Test func anythingThatDoesNotReachTheMock() async {
        let result = await #expect(processExitsWith: .failure, observing: [\.standardErrorContent]) {
            try verify(MockMachine().pack(anything()))
        }
        expect(result, printed: "`pack(_:)` didn't receive the value of `anything()`", pointingHere: true)

        let partOfAnArgument = await #expect(processExitsWith: .failure, observing: [\.standardErrorContent]) {
            try verify(MockStore().add("pie " + anything()))
        }
        expect(partOfAnArgument, printed: "`add(_:)` didn't receive the value of `anything()`", pointingHere: true)
    }
}

#endif
