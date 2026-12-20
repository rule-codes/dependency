import Testing

@testable import Dependency

extension `__DependencyValues Tests`.Test {
    @Suite struct Comprehensive {
        @Suite struct Unit {}
        @Suite struct `Edge Case` {}
        @Suite struct Integration {}
    }
}

extension `__DependencyValues Tests`.Test.Comprehensive.Unit {
    @Test
    func `Values container stores and retrieves values`() {
        withDependencies {
            $0.simple = "stored"
        } operation: {
            #expect(Dependency<Never>.Context.current.simple == "stored")
        }
    }

    @Test
    func `Values container allows multiple keys`() {
        withDependencies {
            $0.simple = "simple"
            $0.eagerChild = 42
        } operation: {
            #expect(Dependency<Never>.Context.current.simple == "simple")
            #expect(Dependency<Never>.Context.current.eagerChild == 42)
        }
    }

    @Test
    func `Values container overwrites existing values`() {
        withDependencies {
            $0.simple = "first"
            $0.simple = "second"
        } operation: {
            #expect(Dependency<Never>.Context.current.simple == "second")
        }
    }

    @Test
    func `Context mode affects default resolution`() {
        withDependencies(mode: .test) { _ in
        } operation: {
            let value = Dependency<Never>.Context.current.modeAware
            #expect(value == "test-default")
        }

        withDependencies(mode: .preview) { _ in
        } operation: {
            let value = Dependency<Never>.Context.current.modeAware
            #expect(value == "preview-default")
        }

        withDependencies(mode: .live) { _ in
        } operation: {
            let value = Dependency<Never>.Context.current.modeAware
            #expect(value == "live-default")
        }
    }
}

extension `__DependencyValues Tests`.Test.Comprehensive.`Edge Case` {
    @Test
    func `Empty modification preserves existing values`() {
        withDependencies {
            $0.simple = "original"
        } operation: {
            withDependencies { _ in

            } operation: {
                let value = Dependency<Never>.Context.current.simple
                #expect(value == "original")
            }
        }
    }

    @Test
    func `Nil-like values can be stored`() {
        withDependencies {
            $0.optionalValue = nil
        } operation: {
            let value = Dependency<Never>.Context.current.optionalValue
            #expect(value == nil)
        }
    }

    @Test
    func `Value types are copied correctly`() {
        struct Counter: Sendable {
            var count: Int
        }

        enum CounterKey: Dependency.Key {
            static var liveValue: Counter { Counter(count: 0) }
            static var testValue: Counter { Counter(count: 0) }
        }

        var captured: Counter?

        withDependencies {
            $0[CounterKey.self] = Counter(count: 10)
        } operation: {
            captured = Dependency<Never>.Context.current[CounterKey.self]
        }

        #expect(captured?.count == 10)
    }

    @Test
    func `Reference types share identity`() {
        final class RefType: Sendable {
            let value: Int
            init(value: Int) { self.value = value }
        }

        enum RefKey: Dependency.Key {
            static var liveValue: RefType { RefType(value: 0) }
            static var testValue: RefType { RefType(value: 0) }
        }

        let shared = RefType(value: 42)

        withDependencies {
            $0[RefKey.self] = shared
        } operation: {
            let retrieved = Dependency<Never>.Context.current[RefKey.self]
            #expect(retrieved === shared)
        }
    }

    @Test
    func `Scope isolation - changes don't leak`() {
        withDependencies {
            $0.simple = "outer"
        } operation: {
            withDependencies {
                $0.simple = "inner"
            } operation: {

                let inner = Dependency<Never>.Context.current.simple
                #expect(inner == "inner")
            }

            let outer = Dependency<Never>.Context.current.simple
            #expect(outer == "outer")
        }
    }

    @Test(.timeLimit(.minutes(1)))
    func `Async scope isolation`() async {
        await withDependencies {
            $0.simple = "async-outer"
        } operation: {
            let tasks = (0..<5).map { i in
                Task {
                    withDependencies {
                        $0.simple = "task-\(i)"
                    } operation: {

                        let value = Dependency<Never>.Context.current.simple
                        #expect(value == "task-\(i)")
                    }
                }
            }

            for task in tasks {
                await task.value
            }

            let outer = Dependency<Never>.Context.current.simple
            #expect(outer == "async-outer")
        }
    }
}

extension `__DependencyValues Tests`.Test.Comprehensive.Integration {
    @Test
    func `withDependencies returns operation result`() {
        let result = withDependencies {
            $0.simple = "for-result"
        } operation: {
            Dependency<Never>.Context.current.simple
        }

        #expect(result == "for-result")
    }

    @Test
    func `withDependencies propagates errors`() throws {
        struct TestError: Swift.Error, Equatable {}

        #expect(throws: TestError.self) {
            try withDependencies {
                $0.simple = "will-throw"
            } operation: {
                throw TestError()
            }
        }
    }

    @Test(.timeLimit(.minutes(1)))
    func `Async withDependencies returns operation result`() async {
        let result = await withDependencies {
            $0.simple = "async-result"
        } operation: {
            await Elsewhere().visit()
            return Dependency<Never>.Context.current.simple
        }

        #expect(result == "async-result")
    }

    @Test(.timeLimit(.minutes(1)))
    func `Async withDependencies propagates errors`() async throws {
        struct AsyncTestError: Swift.Error, Equatable {}

        await #expect(throws: AsyncTestError.self) {
            try await withDependencies {
                $0.simple = "will-throw-async"
            } operation: {
                await Elsewhere().visit()
                throw AsyncTestError()
            }
        }
    }

    @Test(.timeLimit(.minutes(1)))
    func `Context propagates through Task boundaries`() async {
        await withDependencies {
            $0.simple = "task-propagated"
        } operation: {
            let value = await Task {
                Dependency<Never>.Context.current.simple
            }.value

            #expect(value == "task-propagated")
        }
    }

    @Test(.timeLimit(.minutes(1)))
    func `Context propagates through detached tasks with continuation`() async throws {
        await withDependencies {
            $0.simple = "detached-propagated"
        } operation: {
            let task = Dependency<Never>.Context.escape { continuation in
                Task.detached {
                    continuation.yield {
                        Dependency<Never>.Context.current.simple
                    }
                }
            }

            #expect(await task.value == "detached-propagated")
        }
    }
}
