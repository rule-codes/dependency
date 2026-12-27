import Dependency
import Synchronization
import Testing

extension `Dependency Tests` {
    @Suite
    struct `Every entry point reaches its values` {
        enum Name: Dependency.Key {
            static var liveValue: String { "live" }
            static var testValue: String { "live" }
        }

        enum Rehearsed: Dependency.Key.Test {
            typealias Value = String

            static var testValue: String { "test" }
            static var previewValue: String { "preview" }
        }

        enum Refusal: Swift.Error { case refused }

        static func root<T>(_ operation: () throws -> T) rethrows -> T {
            try __DependencyContext.$root.withValue(__DependencyContext.Root(), operation: operation)
        }

        final class Client: Sendable {}

        enum Slow: Dependency.Key {
            static let evaluations = Atomic<Int>(0)
            static let entered = Atomic<Bool>(false)
            static let waiting = Atomic<Bool>(false)

            static var liveValue: Client {
                evaluations.add(1, ordering: .sequentiallyConsistent)
                entered.store(true, ordering: .sequentiallyConsistent)
                while !waiting.load(ordering: .sequentiallyConsistent) {}
                var spins = 0
                while spins < 50_000_000 {
                    spins &+= 1
                    _ = entered.load(ordering: .sequentiallyConsistent)
                }
                return Client()
            }
        }
    }
}

extension `Dependency Tests`.`Every entry point reaches its values` {
    @Test(.timeLimit(.minutes(1)))
    func `a default asked for while it is evaluated is waited for and evaluated once`() async {
        let root = __DependencyContext.Root(mode: .live)

        @Sendable func read() -> Client {
            __DependencyContext.$root.withValue(root) { __Dependency.Scope[Slow.self] }
        }

        async let first = Task.detached { read() }.value
        async let second = Task.detached {
            while !Slow.entered.load(ordering: .sequentiallyConsistent) {}
            Slow.waiting.store(true, ordering: .sequentiallyConsistent)
            return read()
        }.value
        let (one, other) = await (first, second)

        #expect(one === other)
        #expect(Slow.evaluations.load(ordering: .sequentiallyConsistent) == 1)
    }

    @Test(.timeLimit(.minutes(1)))
    func `an async operation runs with the prepared values in reach`() async {
        let seen = await prepareDependencies { store in
            store.set(Name.self, value: "prepared")
        } operation: { () async -> String? in
            return __Dependency.Preparation.current?.get(Name.self)
        }

        #expect(seen == "prepared")
    }

    @Test(.timeLimit(.minutes(1)))
    func `a captured scope runs an async operation with its values`() async {
        let captured = withDependencies {
            $0[Name.self] = "captured"
        } operation: {
            __Dependency.Scope.Captured()
        }

        let read = await captured.run { () async -> String in
            return __Dependency.Scope[Name.self]
        }

        #expect(read == "captured")
    }

    @Test(.timeLimit(.minutes(1)))
    func `an async escape carries the values past a detached task`() async {
        let read = await withDependencies {
            $0[Name.self] = "escaped"
        } operation: {
            await Dependency<Never>.Context.escape { escaped async -> String in
                await Task.detached { escaped.yield { __Dependency.Scope[Name.self] } }.value
            }
        }

        #expect(read == "escaped")
    }

    @Test
    func `values without a mode of their own report the mode of the scope`() {
        __Dependency.Scope.with(mode: .preview) {
            var values = __Dependency.Values()
            #expect(values.mode == nil)
            #expect(values.context == .preview)
            values.context = .live
            #expect(values.mode == .live)
        }
    }
}

extension `Dependency Tests`.`Every entry point reaches its values` {
    @Test
    func `a test-only key gives the default of the mode`() {
        Self.root {
            #expect(__Dependency.Scope.with(mode: .preview) { __Dependency.Scope[Rehearsed.self] } == "preview")
            #expect(__Dependency.Scope.with(mode: .test) { __Dependency.Scope[Rehearsed.self] } == "test")
        }
    }

    @Test
    func `a test-only key reads the scope, then the preparation, then the root`() {
        Self.root {
            prepareDependencies { $0[Rehearsed.self] = "root" }
            #expect(__Dependency.Scope[Rehearsed.self] == "root")
            prepareDependencies {
                $0.set(Rehearsed.self, value: "preparation")
            } operation: {
                #expect(__Dependency.Scope[Rehearsed.self] == "preparation")
                withDependencies {
                    $0[Rehearsed.self] = "scope"
                } operation: {
                    #expect(__Dependency.Scope[Rehearsed.self] == "scope")
                }
            }
        }
    }

    @Test(.timeLimit(.minutes(1)))
    func `an async preparation passes on the error of its operation`() async {
        await #expect(throws: Refusal.refused) {
            try await prepareDependencies { _ in
            } operation: { () async throws(Refusal) -> Int in
                throw .refused
            }
        }
    }

    @Test(.timeLimit(.minutes(1)))
    func `an async scope with a mode also takes values`() async {
        let read = await withDependencies(mode: .test) {
            $0[Name.self] = "set"
        } operation: { () async -> String in
            "\(__Dependency.Scope.mode) \(__Dependency.Scope[Name.self])"
        }

        #expect(read == "test set")
    }
}
