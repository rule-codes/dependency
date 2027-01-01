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

    private enum CountedUnique: __Dependency.Key {
        struct Value: ~Copyable, Sendable {
            let number = 1
        }

        static var liveValue: Value { Value() }
        static var testValue: Value { Value() }
        static var previewValue: Value { Value() }
    }

    private enum CountedScoped: __Dependency.Key {
        struct Value: ~Copyable, ~Escapable, Sendable {
            let number: Int

            @_lifetime(immortal)
            init() { number = 1 }
        }

        static var liveValue: Value {
            @_lifetime(immortal)
            get { Value() }
        }

        static var testValue: Value {
            @_lifetime(immortal)
            get { Value() }
        }

        static var previewValue: Value {
            @_lifetime(immortal)
            get { Value() }
        }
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

        @Test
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

        @Test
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
            Self.record(
                "__Dependency.Values.subscript(_: K.Type) where K.Value: Copyable & Escapable, K: __Dependency.Key",
                expected: 1
            ) {
                values[Counted.self] = 2
                Benchmark.consume(values[Counted.self])
            }
            Self.record(
                "__Dependency.Values.subscript(_: K.Type) where K.Value: Copyable & Escapable, K: __Dependency.Key.Test",
                expected: 1
            ) {
                values[CountedTest.self] = 2
                Benchmark.consume(values[CountedTest.self])
            }
            Self.record("__Dependency.Values.set(_:_:)", expected: 1) { values.set(Counted.self, 3) }
            Self.record("__Dependency.Values.contains(_:)", expected: 0) {
                Benchmark.consume(values.contains(CountedTest.self))
            }
            Self.record(
                "__Dependency.Scope.subscript(_: K.Type) where K.Value: Copyable & Escapable, K: __Dependency.Key",
                expected: 1
            ) { Benchmark.consume(__Dependency.Scope[Counted.self]) }
            Self.record(
                "__Dependency.Scope.subscript(_: K.Type) where K.Value: Copyable & Escapable, K: __Dependency.Key.Test",
                expected: 0
            ) { Benchmark.consume(__Dependency.Scope[CountedTest.self]) }
            Self.record(
                "__Dependency.Scope.peek(_: K.Type, _: (borrowing K.Value) -> R) where K.Value: Copyable & Escapable, K: __Dependency.Key",
                expected: 1
            ) { Benchmark.consume(__Dependency.Scope.peek(Counted.self) { $0 }) }
            Self.record(
                "__Dependency.Scope.peek(_: K.Type, _: (borrowing K.Value) -> R) where K.Value: Escapable, K: __Dependency.Key",
                expected: 0
            ) { Benchmark.consume(__Dependency.Scope.peek(CountedUnique.self) { $0.number }) }
            Self.record(
                "__Dependency.Scope.peek(_: K.Type, _: (borrowing K.Value) -> R) where K: __Dependency.Key",
                expected: 0
            ) { Benchmark.consume(__Dependency.Scope.peek(CountedScoped.self) { $0.number }) }
        }

        @Test
        func `a scope that sets a value makes its box and its table`() async {
            // CEILING: the value is kept in a box, an object, and the scope has its own table of boxes.
            Self.record(
                "__Dependency.Scope.with(mode: Mode?, _: (inout __Dependency.Values) -> Void, operation: () throws(E) -> T)",
                expected: 2
            ) { Benchmark.consume(__Dependency.Scope.with({ $0[Counted.self] = 2 }, operation: { 1 })) }
            await Self.record(
                "__Dependency.Scope.with(mode: Mode?, _: (inout __Dependency.Values) -> Void, operation: () async throws(E) -> T)",
                expected: 2
            ) { Benchmark.consume(await __Dependency.Scope.with({ $0[Counted.self] = 2 }, operation: { 1 })) }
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

        @Test
        func `the root takes a key`() async {
            let root = __DependencyContext.Root(mode: .test)
            Self.record("__DependencyContext.Root.keeps(_:mode:)", expected: 0) {
                Benchmark.consume(root.keeps(CountedTest.self, mode: .test))
            }
        }

        @Test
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

        @Test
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
            Self.record(
                "Dependency.init(_: Key.Type, fileID: StaticString, line: UInt) where Key.Value == Value, Key: __Dependency.Key",
                expected: 1
            ) { Benchmark.consume(Dependency<Int>(Counted.self)) }
            Self.record(
                "Dependency.init(_: Key.Type, fileID: StaticString, line: UInt) where Key.Value == Value, Key: __Dependency.Key.Test",
                expected: 1
            ) { Benchmark.consume(Dependency<Int>(CountedTest.self)) }
        }
    }
#endif
