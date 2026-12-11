internal import Synchronization

@frozen public enum __DependencyContext: Sendable {}

extension __DependencyContext {

    public typealias Mode = __Dependency.Scope.Mode

    public static var mode: Mode {
        __Dependency.Scope.mode
    }

    public static var current: __DependencyValues {
        let scoped = __Dependency.Scope.current
        let prepared = root.values.withLock { $0 }
        return prepared.map { $0.merging(scoped) } ?? scoped
    }
}

extension __DependencyContext {

    @inlinable
    // swift-linter:disable:next compound identifier
    // REASON: the name of dependency's `Dependency.Scope.escape(_:)`, which it forwards to.
    public static func withEscaped<R, E: Swift.Error>(
        _ operation: (Dependency<Never>.Continuation) throws(E) -> R
    ) throws(E) -> R {
        try __Dependency.Scope.escape(operation)
    }

    @inlinable
    // swift-linter:disable:next compound identifier
    // REASON: the name of dependency's `Dependency.Scope.escape(_:)`, which it forwards to.
    public static func withEscaped<R, E: Swift.Error>(
        _ operation: (Dependency<Never>.Continuation) async throws(E) -> R
    ) async throws(E) -> R {
        try await __Dependency.Scope.escape(operation)
    }
}
