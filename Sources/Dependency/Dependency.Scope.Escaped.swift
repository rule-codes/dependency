extension Dependency.Scope {

    public struct Escaped: Sendable {
        @usableFromInline
        internal let values: Dependency.Values

        @usableFromInline
        internal let mode: Mode

        @usableFromInline
        internal init() {
            self.values = Dependency.Scope.current
            self.mode = Dependency.Scope.mode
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

extension Dependency.Scope.Escaped {

    @inlinable
    public func yield<R, E: Swift.Error>(
        _ operation: () throws(E) -> R
    ) throws(E) -> R {
        try Dependency.Scope.with(mode: mode, { $0 = values }, operation: operation)
    }

    @inlinable
    nonisolated(nonsending)
        public func yield<R, E: Swift.Error>(
            _ operation: nonisolated(nonsending) () async throws(E) -> R
        ) async throws(E) -> R
    {
        try await Dependency.Scope.with(mode: mode, { $0 = values }, operation: operation)
    }
}
