#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Dependency
    import Testing

    extension Allocations {
        @Test
        func `__Dependency.Preparation.with(_:operation:) binds a new store`() {
            // CEILING: the operation runs with a new store of prepared values, an object.
            Self.record("__Dependency.Preparation.with(_:operation:)", expected: 1) {
                Benchmark.consume(__Dependency.Preparation.with({ _ in }, operation: { 1 }))
            }
        }

        @Test
        func `prepareDependencies(_:operation:) binds a new store`() {
            // CEILING: the operation runs with a new store of prepared values, an object.
            Self.record("prepareDependencies(_:operation:)", expected: 1) { Benchmark.consume(prepareDependencies({ _ in }, operation: { 1 })) }
        }
    }
#endif
