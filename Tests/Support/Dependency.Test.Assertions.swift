public import Dependency
public import Testing

extension Dependency.Test {

    @inlinable
    public static func assert(
        mode expected: __DependencyContext.Mode,
        sourceLocation: SourceLocation = #_sourceLocation
    ) {
        let actual = Dependency<Never>.Context.mode
        #expect(
            actual == expected,
            "Expected mode \(expected) but got \(actual)",
            sourceLocation: sourceLocation
        )
    }

    @inlinable
    public static func assert<V: Equatable & Sendable>(
        _ keyPath: KeyPath<Dependency<Never>.Values, V>,
        equals expected: V,
        sourceLocation: SourceLocation = #_sourceLocation
    ) {
        let actual = Dependency<Never>.Context.current[keyPath: keyPath]
        #expect(
            actual == expected,
            "Dependency value mismatch",
            sourceLocation: sourceLocation
        )
    }
}

extension Dependency.Test {

    @available(*, deprecated, renamed: "assert(mode:sourceLocation:)")
    @inlinable
    public static func assertMode(
        _ expected: __DependencyContext.Mode,
        sourceLocation: SourceLocation = #_sourceLocation
    ) {
        assert(mode: expected, sourceLocation: sourceLocation)
    }

    @available(*, deprecated, renamed: "assert(_:equals:sourceLocation:)")
    @inlinable
    public static func assertValue<V: Equatable & Sendable>(
        _ keyPath: KeyPath<Dependency<Never>.Values, V>,
        equals expected: V,
        sourceLocation: SourceLocation = #_sourceLocation
    ) {
        assert(keyPath, equals: expected, sourceLocation: sourceLocation)
    }
}
