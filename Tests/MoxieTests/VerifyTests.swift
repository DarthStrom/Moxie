import Moxie
import Testing

@Suite struct VerifyTests {
    let store = MockStore()

    @Test func passesWhenTheCallWasMade() throws {
        store.add("pie")
        store.add("pie")

        try verify(store.add("pie"))
    }

    @Test func failsWhenTheArgumentsDiffer() {
        store.add("pie")

        #expect(throws: VerificationError.self) { try verify(store.add("cake")) }
    }

    @Test func timesMustMatchExactly() throws {
        store.add("pie")
        store.add("pie")

        try verify(store.add("pie"), times: 2)
        try verify(store.add("cake"), times: 0)
        #expect(throws: VerificationError.self) { try verify(store.add("pie"), times: 1) }
        #expect(throws: VerificationError.self) { try verify(store.add("pie"), times: 3) }
    }

    @Test func theCallInsideVerifyLeavesNoTrace() throws {
        when(store.price(of: "pie"), thenReturn: 1, 2)
        try verify(store.price(of: "pie"), times: 0)

        #expect(store.invocations(forFunction: "price") == 0)
        #expect(store.price(of: "pie") == 1)
    }

    @Test func worksForFunctionsThatReturnValues() throws {
        try verify(store.get(1), times: 0)
        try verify(store.price(of: "pie"), times: 0)
        try verify(try store.load(1), times: 0)

        when(store.apply(anything(placeholder: Coupon(percent: 0))), thenReturn: 5)
        _ = store.apply(Coupon(percent: 10))
        try verify(store.apply(anything(placeholder: Coupon(percent: 0))))
    }

    @Test func worksForFunctionsThatOnlyThrow() throws {
        when(try store.load(1), thenThrow: StoreError.missing)
        _ = try? store.load(1)

        try verify(try store.load(1), times: 1)
    }
}
