import Moxie
import Testing

@Suite struct AsyncTests {
    let store = MockStore()

    @Test func asyncFunctions() async throws {
        await when(try await store.fetch(1), thenReturn: Item("Pie"), Item("Cake"))
        await when(try await store.fetch(2), thenThrow: StoreError.missing)

        #expect(try await store.fetch(1) == Item("Pie"))
        #expect(try await store.fetch(1) == Item("Cake"))
        await #expect(throws: StoreError.missing) { try await store.fetch(2) }

        await store.save(Item("Pie"))
        try await verify(await store.save(Item("Pie")))
        try await verify(try await store.fetch(anything()), times: 3)
        await #expect(throws: VerificationError.self) { try await verify(await store.save(Item("Cake"))) }
    }

    @Test func syncFunctionsInAnAsyncTest() async throws {
        await when(store.price(of: "pie"), thenReturn: 5)
        #expect(store.price(of: "pie") == 5)

        store.add("pie")
        try await verify(store.add("pie"), times: 1)
    }
}
