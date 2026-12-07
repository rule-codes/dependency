extension __Dependency {

    /// A dependency: its live value, and the values it takes in a preview and in a test.
    public protocol Key<Value>: __DependencyKeyLive, __DependencyKeyTest
    where Value: ~Copyable & ~Escapable {}
}

extension __Dependency.Key where Value: Copyable & Escapable {

    @inlinable
    // swift-linter:disable:next compound identifier
    // REASON: the default witness of the requirement `previewValue`, named beside `liveValue` and `testValue`, which `__Dependency.Key` fixes for every key in the fleet.
    public static var previewValue: Value { liveValue }

    @inlinable
    // swift-linter:disable:next compound identifier
    // REASON: the default witness of the requirement `testValue` that `__Dependency.Key` declares; the fleet's lint accepts `liveValue` and `testValue` at every conformance (control "compound identifier dependency key witness").
    public static var testValue: Value { previewValue }
}

extension __Dependency.Key where Value: ~Copyable & ~Escapable {

    /// A dependency with no live value: only a test value and a preview value.
    public typealias Test = __DependencyKeyTest
}
