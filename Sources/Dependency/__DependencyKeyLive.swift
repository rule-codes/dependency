public protocol __DependencyKeyLive<Value>: Sendable {

    associatedtype Value: ~Copyable & ~Escapable & Sendable

    static var liveValue: Value { get }

    static var testValue: Value { get }
}
