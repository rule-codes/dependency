#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Dependency
    import Testing

    private enum Counted: __Dependency.Key {
        static let liveValue = 1
    }

    private enum CountedTest: __Dependency.Key.Test {
        typealias Value = Int
        static let testValue = 1
    }

    private enum CountedStrict: __Dependency.Key.Strict {
        static let liveValue = 1
    }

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

        @Test(.timeLimit(.minutes(1)))
        func `Preparation.with by signature binds a new store`() async {
            // CEILING: the operation runs with a new store of prepared values, an object.
            Self.record(
                "__Dependency.Preparation.with(_: (Store) -> Void, operation: () throws(E) -> T)",
                expected: 1
            ) { Benchmark.consume(__Dependency.Preparation.with({ _ in }, operation: { 1 })) }
            await Self.record(
                "__Dependency.Preparation.with(_: (Store) -> Void, operation: () async throws(E) -> T)",
                expected: 1
            ) { Benchmark.consume(await __Dependency.Preparation.with({ _ in }, operation: { 1 })) }
        }

        @Test(.timeLimit(.minutes(1)))
        func `prepareDependencies by signature binds a new store`() async {
            // CEILING: the operation runs with a new store of prepared values, an object.
            Self.record(
                "prepareDependencies(_: (__Dependency.Preparation.Store) -> Void, operation: () throws(E) -> T)",
                expected: 1
            ) { Benchmark.consume(prepareDependencies({ _ in }, operation: { 1 })) }
            await Self.record(
                "prepareDependencies(_: (__Dependency.Preparation.Store) -> Void, operation: () async throws(E) -> T)",
                expected: 1
            ) { Benchmark.consume(await prepareDependencies({ _ in }, operation: { 1 })) }
        }

        @Test
        func `a key is read through the values and the scope`() {
            var values = __Dependency.Values()
            Self.record("__Dependency.Values.subscript(_: K.Type)", expected: 1) {
                values[Counted.self] = 2
                Benchmark.consume(values[Counted.self])
            }
            Self.record("__Dependency.Values.set(_:_:)", expected: 1) { values.set(Counted.self, 3) }
            Self.record("__Dependency.Values.contains(_:)", expected: 0) {
                Benchmark.consume(values.contains(CountedTest.self))
            }
            Self.record("__Dependency.Scope.subscript(_: K.Type)", expected: 1) {
                Benchmark.consume(__Dependency.Scope[Counted.self])
            }
            Self.record("__Dependency.Scope.value(_:)", expected: 1) {
                Benchmark.consume(__Dependency.Scope.value(Counted.self))
            }
            Self.record("__Dependency.Scope.peek(_: K.Type, _: (borrowing K.Value) -> R)", expected: 1) {
                Benchmark.consume(__Dependency.Scope.peek(Counted.self) { $0 })
            }
        }

        @Test
        func `the strict and test keys give their test values`() {
            Self.record("__DependencyKeyTest.testValue", expected: 0) { Benchmark.consume(CountedTest.testValue) }
            Self.record("__DependencyKeyTest.previewValue", expected: 0) { Benchmark.consume(CountedTest.previewValue) }
            Self.record("__Dependency.Key.testValue", expected: 0) { Benchmark.consume(Counted.testValue) }
            Self.record("__Dependency.Key.previewValue", expected: 0) { Benchmark.consume(Counted.previewValue) }
            Self.record("__DependencyKeyStrict.testValue", expected: 0) { Benchmark.consume(CountedStrict.liveValue) }
        }

        @Test
        func `a store keeps a test key`() {
            let store = __Dependency.Preparation.Store()
            Self.record("__Dependency.Preparation.Store.set(_:value:)", expected: 1) {
                store.set(CountedTest.self, value: 2)
            }
            Self.record("__Dependency.Preparation.Store.get(_:)", expected: 0) {
                Benchmark.consume(store.get(CountedTest.self))
            }
            Self.record("__Dependency.Preparation.Store.peek(_:_:)", expected: 0) {
                Benchmark.consume(store.peek(CountedTest.self) { $0 })
            }
            Self.record("__Dependency.Preparation.Store.remove(_:)", expected: 0) {
                Benchmark.consume(store.remove(CountedTest.self))
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `the root and the stack take a key`() async {
            let root = __DependencyContext.Root(mode: .test)
            Self.record("__DependencyContext.Root.keeps(_:mode:)", expected: 0) {
                Benchmark.consume(root.keeps(CountedTest.self, mode: .test))
            }
            Self.record("__Dependency.Resolution.Stack.push(_: K.Type, mode: __Dependency.Scope.Mode, operation: () -> Result<T, __Dependency.Resolution.Error>)", expected: 2) {
                Benchmark.consume(__Dependency.Resolution.Stack.push(Counted.self, mode: .test) { .success(1) })
            }
            await Self.record("__Dependency.Resolution.Stack.push(_: K.Type, mode: __Dependency.Scope.Mode, operation: () async -> Result<T, __Dependency.Resolution.Error>)", expected: 2) {
                Benchmark.consume(await __Dependency.Resolution.Stack.push(Counted.self, mode: .test) { .success(1) })
            }
            Self.record("__Dependency.Resolution.Trace.init(stack:mode:)", expected: 1) {
                Benchmark.consume(__Dependency.Resolution.Trace(stack: [], mode: .test))
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `the mode picks a scope`() async {
            Self.record(
                "withDependencies(mode: __DependencyContext.Mode, _: ((inout __Dependency.Values) -> Void)?, operation: () throws(E) -> T)",
                expected: 1
            ) { Benchmark.consume(withDependencies(mode: .test, nil, operation: { 1 })) }
            await Self.record(
                "withDependencies(mode: __DependencyContext.Mode, _: ((inout __Dependency.Values) -> Void)?, operation: () async throws(E) -> T)",
                expected: 1
            ) { Benchmark.consume(await withDependencies(mode: .test, nil, operation: { 1 })) }
        }

        @Test(.timeLimit(.minutes(1)))
        func `an escaped scope yields`() async {
            let escaped = __Dependency.Scope.escape { $0 }
            Self.record("__Dependency.Scope.Escaped.yield(_: () throws(E) -> R)", expected: 1) {
                Benchmark.consume(escaped.yield { 1 })
            }
            await Self.record("__Dependency.Scope.Escaped.yield(_: () async throws(E) -> R)", expected: 1) {
                Benchmark.consume(await escaped.yield { 1 })
            }
        }

        @Test
        func `a dependency takes a key`() {
            // CEILING: the property wrapper keeps the values it was made in, an object.
            Self.record("Dependency.init(_: Key.Type, fileID: StaticString, line: UInt)", expected: 1) {
                Benchmark.consume(Dependency<Int>(Counted.self))
                Benchmark.consume(Dependency<Int>(CountedTest.self))
            }
        }
    }
#endif
