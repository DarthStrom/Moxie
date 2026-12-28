/// A hand-written stand-in for a dependency of the code being tested.
///
/// ```swift
/// final class MockStore: Mock, Store {
///     let moxie = Moxie()
///
///     func add(_ item: String) { call(item) }
///     func get(_ index: Int) -> Item? { call(index) }
///     func load(_ id: Int) throws -> Item { try callThrowing(id) }
/// }
/// ```
public protocol Mock {
    var moxie: Moxie { get }
}

// MARK: - In a mock

public extension Mock {

    /// Records a call to the current function, and returns what was stubbed for it.
    ///
    /// With no matching stub, it returns `nil` if the function returns an optional. Otherwise it stops the test.
    ///
    /// - Parameter arguments: The function's arguments, in order and unchanged.
    func call<T>(_ arguments: Any?..., function: String = #function) -> T {
        moxie.respondWithoutThrowing(to: function, with: arguments)
    }

    /// Records a call to the current function, which returns nothing.
    ///
    /// - Parameter arguments: The function's arguments, in order and unchanged.
    func call(_ arguments: Any?..., function: String = #function) {
        moxie.respondWithoutThrowing(to: function, with: arguments) as Void
    }

    /// Records a call to the current function, and returns what was stubbed for it or throws the stubbed error.
    ///
    /// With no matching stub, it returns `nil` if the function returns an optional. Otherwise it stops the test
    /// instead of throwing, because the code being tested might catch the error and hide the mistake.
    ///
    /// - Parameter arguments: The function's arguments, in order and unchanged.
    func callThrowing<T>(_ arguments: Any?..., function: String = #function) throws -> T {
        try moxie.respond(to: function, with: arguments)
    }

    /// Records a call to the current function, which returns nothing, and throws the stubbed error if there is one.
    ///
    /// - Parameter arguments: The function's arguments, in order and unchanged.
    func callThrowing(_ arguments: Any?..., function: String = #function) throws {
        try moxie.respond(to: function, with: arguments) as Void
    }
}

// MARK: - By name

public extension Mock {

    /// Sets a return value for a stubbed function call, whatever its arguments are.
    ///
    /// - Parameters:
    ///     - function:       The name of the stubbed function, such as `get` or `get(_:)`.
    ///     - return:         The values to return when the stubbed function is called. The last one repeats.
    ///                             With no values, the function's stubs are removed.
    func stub(function: String, return values: Any?...) {
        moxie.stub(function: function, return: values)
    }

    /// Sets an error to throw when the stubbed function is called, whatever its arguments are.
    ///
    /// - Parameters:
    ///     - function:       The name of the stubbed function, such as `load` or `load(_:)`.
    ///     - throw:          The error to throw. The mock has to use `callThrowing`.
    func stub(function: String, throw error: any Error) {
        moxie.add(Stubbing(function: function, outcomes: [.throwError(error)]))
    }

    /// Sets a closure to run when the stubbed function is called, whatever its arguments are.
    ///
    /// The closure can use this mock. If the mock is called from several threads at once, so is the closure.
    ///
    /// - Parameters:
    ///     - function:       The name of the stubbed function, such as `get` or `get(_:)`.
    ///     - do:             Receives the arguments of the call, and returns the value for it or throws an error.
    func stub(function: String, do action: @escaping (_ arguments: [Any?]) throws -> Any?) {
        moxie.add(Stubbing(function: function, outcomes: [.run(action)]))
    }

    /// The value that has been specified for the stubbed function.
    ///
    /// Stops the test if the specified value isn't a `T`.
    ///
    /// - Parameters:
    ///     - forFunction:    The name of the stubbed function.
    ///
    /// - Returns: The previously specified value (via `stub`) for the function call or `nil` if none was specified.
    func value<T>(forFunction function: String) -> T? {
        moxie.value(forFunction: function)
    }

    /// The number of invocations for the function with the parameters specified.
    ///
    /// - Parameters:
    ///     - forFunction: The name of the invoked function.
    ///
    /// - Returns: The number of invocations of the function with the parameters specified.
    func invocations(forFunction function: String) -> Int {
        moxie.invocations(forFunction: function)
    }

    /// Was the function was invoked with the given parameters?
    ///
    /// - Parameters:
    ///     - function: The name of the invoked function.
    ///
    /// - Returns: `true` if the number of invocations is one or more.
    func invoked(function: String) -> Bool {
        moxie.invoked(function: function)
    }

    /// The parameters for a function invocation.
    ///
    /// - Parameters:
    ///     - forFunction: The name of the invoked function.
    ///     - invocation: The ordinal number of the invocation (1-based, default 1)
    /// - Returns: The parameters for the invocaton in an array
    func parameters(forFunction function: String, invocation: Int = 1) -> [Any?] {
        moxie.parameters(forFunction: function, invocation: invocation)
    }

    /// Records that a function was invoked with the given parameters.
    ///
    /// - Parameters:
    ///     - function:      The name of the invoked function.
    ///     - wasCalledWith: An array containing parameters of the invoked function.
    func record(function: String, wasCalledWith parameters: [Any?] = []) {
        moxie.record(function: function, wasCalledWith: parameters)
    }

    /// A description of interactions with the mocked function.
    ///
    /// - Parameter withFunction: The name of the mocked function.
    ///
    /// - Returns: A description of interactions.
    func interactions(withFunction function: String) -> String {
        moxie.interactions(withFunction: function)
    }

    /// Removes all stubs and recorded calls.
    func reset() {
        moxie.reset()
    }
}
