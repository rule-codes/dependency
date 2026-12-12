#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Dependency
    import Testing

    extension Allocations {
        @Test
        func `__Dependency.Preparation.with(_:operation:) binds a new store`() {
            // CEILING: binding a task-local value outside a task allocates the binding.
            Self.record("__Dependency.Preparation.with(_:operation:)", expected: 2) {
                Benchmark.consume(__Dependency.Preparation.with({ _ in }, operation: { 1 }))
            }
        }

        @Test
        func `prepareDependencies(_:operation:) binds a new store`() {
            // CEILING: binding a task-local value outside a task allocates the binding.
            Self.record("prepareDependencies(_:operation:)", expected: 2) { Benchmark.consume(prepareDependencies({ _ in }, operation: { 1 })) }
        }

        @Test
        func `withDependencies(_:operation:) binds its scope`() {
            // CEILING: binding a task-local value outside a task allocates the binding.
            Self.record("withDependencies(_:operation:)", expected: 1) { Benchmark.consume(withDependencies({ _ in }, operation: { 1 })) }
        }
    }
#endif
