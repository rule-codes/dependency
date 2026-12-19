internal import Synchronization

@frozen public enum __DependencyContext: Sendable {}

extension __DependencyContext {

    public typealias Mode = __Dependency.Scope.Mode

    public static var mode: Mode {
        __Dependency.Scope.mode
    }

    public static var current: __Dependency.Values {
        let scoped = __Dependency.Scope.current
        let prepared = root.values.withLock { $0 }
        return prepared.map { $0.merging(scoped) } ?? scoped
    }
}

extension __DependencyContext {

    @inlinable
    public static func escape<R, E: Swift.Error>(
        _ operation: (Dependency<Never>.Escaped) throws(E) -> R
    ) throws(E) -> R {
        try __Dependency.Scope.escape(operation)
    }

    @inlinable
    public static func escape<R, E: Swift.Error>(
        _ operation: (Dependency<Never>.Escaped) async throws(E) -> R
    ) async throws(E) -> R {
        try await __Dependency.Scope.escape(operation)
    }
}
