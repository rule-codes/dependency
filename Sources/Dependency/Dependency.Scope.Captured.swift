extension __Dependency.Scope {

    public final class Captured: Sendable {

        public let values: __Dependency.Values

        @inlinable
        public init() {
            self.values = __Dependency.Scope.current
        }
    }
}

extension __Dependency.Scope.Captured {

    @inlinable
    public func run<R, E: Swift.Error>(
        _ operation: () throws(E) -> R
    ) throws(E) -> R {
        try __Dependency.Scope.with(
            { values in
                let mode = values._mode
                let chosen = values._chosen
                values = self.values
                values._mode = mode
                values._chosen = chosen
            },
            operation: operation
        )
    }

    @inlinable
    nonisolated(nonsending)
        public func run<R, E: Swift.Error>(
            _ operation: nonisolated(nonsending) () async throws(E) -> R
        ) async throws(E) -> R
    {
        try await __Dependency.Scope.with(
            { values in
                let mode = values._mode
                let chosen = values._chosen
                values = self.values
                values._mode = mode
                values._chosen = chosen
            },
            operation: operation
        )
    }
}
