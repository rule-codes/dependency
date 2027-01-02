public protocol __DependencyKeyTest<Value>: Sendable {

    associatedtype Value: ~Copyable & ~Escapable & Sendable = Self

    static var testValue: Value { get }

    static var previewValue: Value { get }
}

extension __DependencyKeyTest where Value: Copyable & Escapable {

    @inlinable
    public static var previewValue: Value { testValue }
}
