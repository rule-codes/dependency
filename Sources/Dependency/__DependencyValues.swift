public typealias __DependencyValues = __Dependency.Values

extension __Dependency.Values {
    public var context: __Dependency.Scope.Mode {
        get { _mode ?? __Dependency.Scope.mode }
        set { mode = newValue }
    }
}

extension __Dependency.Values {
    @inlinable
    public func _scope<T, E: Swift.Error>(
        _ operation: () throws(E) -> T
    ) throws(E) -> T {
        try __Dependency.Scope.with({ $0 = self }, operation: operation)
    }

    @inlinable
    nonisolated(nonsending)
        public func _scope<T, E: Swift.Error>(
            _ operation: nonisolated(nonsending) () async throws(E) -> T
        ) async throws(E) -> T
    {
        try await __Dependency.Scope.with({ $0 = self }, operation: operation)
    }
}
