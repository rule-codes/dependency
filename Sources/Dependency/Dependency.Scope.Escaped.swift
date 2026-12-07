extension __Dependency.Scope {

    public struct Escaped: Sendable {
        @usableFromInline
        internal let values: __Dependency.Values

        @usableFromInline
        internal let mode: Mode

        @usableFromInline
        internal init() {
            self.values = __Dependency.Scope.current
            self.mode = __Dependency.Scope.mode
        }
    }

    @inlinable
    public static func escape<R, E: Swift.Error>(
        _ operation: (Escaped) throws(E) -> R
    ) throws(E) -> R {
        try operation(Escaped())
    }

    @inlinable
    public static func escape<R, E: Swift.Error>(
        _ operation: (Escaped) async throws(E) -> R
    ) async throws(E) -> R {
        try await operation(Escaped())
    }
}

extension __Dependency.Scope.Escaped {

    @inlinable
    public func yield<R, E: Swift.Error>(
        _ operation: () throws(E) -> R
    ) throws(E) -> R {
        try __Dependency.Scope.with(mode: mode, { $0 = values }, operation: operation)
    }

    @inlinable
    nonisolated(nonsending)
        public func yield<R, E: Swift.Error>(
            _ operation: nonisolated(nonsending) () async throws(E) -> R
        ) async throws(E) -> R
    {
        try await __Dependency.Scope.with(mode: mode, { $0 = values }, operation: operation)
    }
}
