public import Dependency

extension Dependency {

    public enum Test {}
}

extension Dependency.Test {

    public static func with<T, E: Swift.Error>(
        overrides modify: @escaping (inout __Dependency.Values) -> Void,
        operation: () throws(E) -> T
    ) throws(E) -> T {
        try __Dependency.Scope.with(
            mode: .test,
            { values in modify(&values) },
            operation: operation
        )
    }

    nonisolated(nonsending)
        public static func with<T, E: Swift.Error>(
            overrides modify: @escaping (inout __Dependency.Values) -> Void,
            operation: nonisolated(nonsending) () async throws(E) -> T
        ) async throws(E) -> T
    {
        try await __Dependency.Scope.with(
            mode: .test,
            { values in modify(&values) },
            operation: operation
        )
    }
}
