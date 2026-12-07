extension Dependency.Scope {

    public final class Captured: Sendable {

        public let values: Dependency.Values

        @inlinable
        public init() {
            self.values = Dependency.Scope.current
        }
    }
}

extension Dependency.Scope.Captured {

    @inlinable
    public func run<R, E: Swift.Error>(
        _ operation: () throws(E) -> R
    ) throws(E) -> R {
        try Dependency.Scope.with(
            { values in
                let mode = values._mode
                values = self.values
                values._mode = mode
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
        try await Dependency.Scope.with(
            { values in
                let mode = values._mode
                values = self.values
                values._mode = mode
            },
            operation: operation
        )
    }
}
