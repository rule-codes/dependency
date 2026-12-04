public import Witness

extension Dependency {

    public protocol Key: Sendable, Witness.`Protocol` {

        associatedtype Value: ~Copyable & ~Escapable & Sendable

        static var liveValue: Value { get }

        static var testValue: Value { get }
    }
}

extension Dependency.Key where Value: Copyable & Escapable {

    // swift-linter:disable:next compound identifier
    // REASON: the default witness of the requirement `testValue` that `Dependency.Key` declares; the fleet's lint accepts `liveValue` and `testValue` at every conformance (control "compound identifier dependency key witness").
    public static var testValue: Value { liveValue }
}

@available(*, deprecated, renamed: "Dependency.Key")
public typealias __DependencyKey = Dependency.Key
