import Moxie
import Testing

@Suite struct ConcurrencyTests {
    let store = MockStore()

    @Test func everyConcurrentCallIsRecorded() async throws {
        await withTaskGroup(of: Void.self) { group in
            for number in 0..<20_000 {
                group.addTask { [store] in store.add("\(number % 10)") }
            }
        }

        #expect(store.invocations(forFunction: "add") == 20_000)
        try await verify(store.add("3"), times: 2_000)
    }

    @Test func eachValueOfASequenceIsUsedOnce() async {
        store.stub(function: "price", return: 0, 1, 2, 3, 4, 5, 6, 7, 8, 9)

        let prices = await withTaskGroup(of: Int.self) { group in
            for _ in 0..<10 {
                group.addTask { [store] in store.price(of: "pie") }
            }
            return await group.reduce(into: []) { $0.append($1) }
        }

        #expect(prices.sorted() == Array(0...9))
    }

    @Test(arguments: 0..<200)
    func parallelTestsDoNotAffectEachOther(number: Int) throws {
        let store = MockStore()

        when(store.price(of: anything()), thenReturn: number)
        #expect(store.price(of: "pie") == number)

        store.add("\(number)")
        try verify(store.add("\(number)"), times: 1)
        try verify(store.add(anything()), times: 1)
    }

    @Test func callsFromOtherTasksAreNotPartOfARehearsal() async throws {
        let calls = Task { [store] in
            while !Task.isCancelled {
                store.add("background")
                await Task.yield()
            }
        }
        for number in 0..<500 {
            await when(try await store.fetch(number), thenReturn: Item("\(number)"))
            #expect(try await store.fetch(number) == Item("\(number)"))
        }
        calls.cancel()
        await calls.value

        try await verify(store.add("background"), times: store.invocations(forFunction: "add"))
    }
}
