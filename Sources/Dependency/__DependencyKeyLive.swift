/// The live half of `__Dependency.Key`. It declares the value type beside `liveValue`, so a key's value type is
/// inferred from its `liveValue` alone.
public protocol __DependencyKeyLive<Value>: Sendable {

    associatedtype Value: ~Copyable & ~Escapable & Sendable

    static var liveValue: Value { get }

    static var testValue: Value { get }
}
