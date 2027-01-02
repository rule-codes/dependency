public protocol __DependencyKeyStrict: __Dependency.Key {}

extension __DependencyKeyStrict {

    public static var testValue: Value {
        __Dependency.Diagnostics.stop(
            """
            '\(Self.self)' is a strict dependency that must be explicitly overridden in tests.

            Override in your test:
                withDependencies {
                    $0[\(Self.self).self] = .testDouble
                } operation: {
                    // ...
                }
            """
        )
    }
}

extension __Dependency.Key where Value: ~Copyable & ~Escapable {

    public typealias Strict = __DependencyKeyStrict
}
