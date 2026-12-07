/// The dependency values, under the name that key paths and closures in other packages are written against.
public typealias __DependencyValues = __Dependency.Values

extension __Dependency.Values {
    /// The mode these values resolve in: their own when one is set, otherwise the mode of the scope.
    public var context: __Dependency.Scope.Mode {
        get { _mode ?? __Dependency.Scope.mode }
        set { _mode = newValue }
    }
}

extension __Dependency.Values {
    /// Runs the operation with these values as the scope, so a default value that reads its own dependencies
    /// reads them from these values.
    @inlinable
    public func _scope<T, E: Swift.Error>(
        _ operation: () throws(E) -> T
    ) throws(E) -> T {
        try __Dependency.Scope.with(mode: _mode, { $0 = self }, operation: operation)
    }

    @inlinable
    nonisolated(nonsending)
        public func _scope<T, E: Swift.Error>(
            _ operation: nonisolated(nonsending) () async throws(E) -> T
        ) async throws(E) -> T
    {
        try await __Dependency.Scope.with(mode: _mode, { $0 = self }, operation: operation)
    }
}
