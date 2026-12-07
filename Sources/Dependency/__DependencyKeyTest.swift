/// `__Dependency.Key.Test`, under a name a protocol can refine: Swift cannot nest a protocol in a protocol.
public protocol __DependencyKeyTest<Value>: Sendable {

    associatedtype Value: ~Copyable & ~Escapable & Sendable = Self

    static var testValue: Value { get }

    static var previewValue: Value { get }
}

extension __DependencyKeyTest where Value: Copyable & Escapable {

    @inlinable
    // swift-linter:disable:next compound identifier
    // REASON: the default witness of this protocol's own requirement, named beside `liveValue` and `testValue`, which `__Dependency.Key` fixes for every key in the fleet.
    public static var previewValue: Value { testValue }
}
