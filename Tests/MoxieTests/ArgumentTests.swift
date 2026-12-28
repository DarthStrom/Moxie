import Foundation
import Moxie
import Testing

private final class Token {}
private enum Direction { case up, down }
private protocol Logger {}
private struct ConsoleLogger: Logger {}

extension Item: PlaceholderProviding {
    static var placeholder: Item { Item("placeholder") }
}

private final class MockApp: Mock {
    let moxie = Moxie()

    func use(_ token: Token) -> String? { call(token) }
    func make<T>(_ type: T.Type) -> T? { call(type) }
    func maybe<T>(_ value: T) -> String? { call(value) }
    func show(_ text: Int) -> String? { call(text) }
    func show(_ text: String) -> String? { call(text) }
    func animate(_ on: Bool, loop: Bool, speed: Int) -> String? { call(on, loop, speed) }
    func search(_ text: String?, after: String?, limit: Int?) -> String? { call(text, after, limit) }
    func tag(_ add: [String], _ remove: [String]) -> String? { call(add, remove) }
    func run(_ logger: any Logger, then done: @escaping () -> Void) -> String? { call(logger, done) }
    func turn(_ first: Direction, _ second: Direction) -> String? { call(first, second) }
    func numbers(_ a: Int8, _ b: UInt8, _ c: Int32, _ d: UInt64, _ e: Float, _ f: Double, _ g: Decimal) { call(a, b, c, d, e, f, g) }
    func values(_ a: Date, _ b: URL, _ c: UUID, _ d: Data, _ e: Set<Int>, _ f: [String: Int], _ g: [Coupon]) { call(a, b, c, d, e, f, g) }
}

@Suite struct ArgumentTests {
    private let app = MockApp()

    @Test func objectsMatchByIdentity() {
        let token = Token()
        when(app.use(token), thenReturn: "same")

        #expect(app.use(token) == "same")
        #expect(app.use(Token()) == nil)
    }

    @Test func typesMatchThemselves() {
        when(app.make(Int.self), thenReturn: 5)
        when(app.make(String.self), thenReturn: "five")

        #expect(app.make(Int.self) == 5)
        #expect(app.make(String.self) == "five")
        #expect(app.make(Double.self) == nil)
    }

    @Test func optionalsInGenericFunctionsMatch() {
        when(app.maybe(nil as Int?), thenReturn: "nothing")
        when(app.maybe(1 as Int?), thenReturn: "one")

        #expect(app.maybe(nil as Int?) == "nothing")
        #expect(app.maybe(1 as Int?) == "one")
        #expect(app.maybe(2 as Int?) == nil)

        when(app.maybe(anything(placeholder: nil as Coupon?)), thenReturn: "any")
        #expect(app.maybe(nil as String?) == "any")
        #expect(app.parameters(forFunction: "maybe")[0] == nil)
    }

    @Test func overloadsThatDifferByTypeAreSeparate() {
        when(app.show(1), thenReturn: "number")
        when(app.show("1"), thenReturn: "text")

        #expect(app.show(1) == "number")
        #expect(app.show("1") == "text")
    }

    @Test func aDifferentNumberOfArgumentsDoesNotMatch() throws {
        app.record(function: "show(_:)", wasCalledWith: [1, 2])

        try verify(app.show(1), times: 0)
        try verify(app.show(anything() as Int), times: 0)
    }

    // MARK: - anything()

    @Test func anythingMatchesEveryValueIncludingNil() throws {
        when(app.search("a", after: anything(), limit: anything()), thenReturn: "found")

        #expect(app.search("a", after: "b", limit: 3) == "found")
        #expect(app.search("a", after: nil, limit: nil) == "found")
        #expect(app.search("b", after: nil, limit: nil) == nil)
        try verify(app.search(anything(), after: anything(), limit: anything()), times: 3)
    }

    @Test func commonValuesAreNotMistakenForAnything() {
        when(app.search(nil, after: anything(), limit: nil), thenReturn: "nil")
        #expect(app.search(nil, after: "a", limit: nil) == "nil")
        #expect(app.search("a", after: "a", limit: nil) == nil)

        when(app.tag([], anything()), thenReturn: "empty")
        #expect(app.tag([], ["a"]) == "empty")
        #expect(app.tag(["a"], []) == nil)
    }

    @Test(arguments: [true, false], [true, false])
    func anythingCanBeMixedWithRealBools(on: Bool, loop: Bool) throws {
        when(app.animate(on, loop: anything(), speed: anything()), thenReturn: "first")
        when(app.animate(anything(), loop: loop, speed: 7), thenReturn: "second")

        #expect(app.animate(on, loop: loop, speed: 1) == "first")
        #expect(app.animate(on, loop: !loop, speed: 1) == "first")
        #expect(app.animate(!on, loop: loop, speed: 7) == "second")
        #expect(app.animate(!on, loop: !loop, speed: 7) == nil)
        try verify(app.animate(anything(), loop: anything(), speed: 7), times: 2)
    }

    @Test func anythingWorksForClosuresAndProtocolsWithAPlaceholder() throws {
        when(app.run(anything(placeholder: ConsoleLogger()), then: anything(placeholder: {})), thenReturn: "ran")

        #expect(app.run(ConsoleLogger(), then: { print("done") }) == "ran")
        when(app.turn(.up, anything(placeholder: .down)), thenReturn: "up")
        #expect(app.turn(.up, .up) == "up")
        #expect(app.turn(.down, .up) == nil)
    }

    @Test func anythingWorksForYourOwnTypes() async throws {
        let store = MockStore()
        await store.save(Item("Pie"))

        try await verify(await store.save(anything()), times: 1)
    }

    @Test func anythingWorksForCommonTypes() throws {
        app.numbers(1, 2, 3, 4, 5, 6, 7)
        try verify(app.numbers(1, anything(), anything(), 4, anything(), anything(), anything()), times: 1)
        try verify(app.numbers(anything(), 2, 3, anything(), 5, 6, 7), times: 1)

        app.values(Date(), URL(fileURLWithPath: "/"), UUID(), Data(), [], [:], [])
        try verify(
            app.values(anything(), anything(), anything(), anything(), anything(), anything(), anything()),
            times: 1)
    }
}
