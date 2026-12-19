extension __Dependency {

    public protocol Key<Value>: __DependencyKeyLive, __DependencyKeyTest
    where Value: ~Copyable & ~Escapable {}
}

extension __Dependency.Key where Value: Copyable & Escapable {

    @inlinable
    public static var previewValue: Value { liveValue }

    @inlinable
    public static var testValue: Value { previewValue }
}

extension __Dependency.Key where Value: ~Copyable & ~Escapable {

    public typealias Test = __DependencyKeyTest
}
