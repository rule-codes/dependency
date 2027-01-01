import Dependency
import Standard_Library_Extensions_Test_Support
import Synchronization
import Testing

extension `Dependency Tests` {
    @Suite
    struct `A root keeps defaults` {
        final class Client: Sendable {
            let name: String

            init(_ name: String = "default") { self.name = name }
        }

        enum Service: Dependency.Key {
            static var liveValue: Client { Client("live") }
            static var testValue: Client { Client("test") }
        }

        enum Prepared: Dependency.Key {
            static var liveValue: Client { Client("live") }
        }

        enum Name: Dependency.Key {
            static var liveValue: String { "live" }
        }

        enum Greeting: Dependency.Key {
            static var liveValue: Client { Client("hello " + __Dependency.Scope[Name.self]) }
        }

        enum Counted: Dependency.Key {
            static let evaluations = Atomic<Int>(0)

            static var liveValue: Client {
                evaluations.add(1, ordering: .sequentiallyConsistent)
                return Client("counted")
            }
        }

        struct Unique: ~Copyable, Sendable {
            let id: Int
        }

        final class Reader: Sendable {
            let log: Log

            init(_ log: Log) { self.log = log }

            deinit { log.append(__Dependency.Scope[Name.self]) }
        }

        final class Log: Sendable {
            // SAFETY: a deinit writes here, and a deinit cannot wait for an actor.
            private let entries = Mutex<[String]>([])

            var all: [String] { entries.withLock { $0 } }

            func append(_ entry: String) { entries.withLock { $0.append(entry) } }
        }

        enum Held: Dependency.Key {
            @TaskLocal static var log = Log()

            static var liveValue: Reader { Reader(log) }
        }

        enum Handed: Dependency.Key {
            static let started = Atomic<Int>(0)

            static var liveValue: Task<String, Never> {
                let before = started.load(ordering: .sequentiallyConsistent)
                let reader = Task<String, Never> {
                    started.add(1, ordering: .sequentiallyConsistent)
                    _ = __Dependency.Scope[Handed.self]
                    return "read"
                }
                for _ in 0..<100_000 where started.load(ordering: .sequentiallyConsistent) == before {}
                return reader
            }
        }

        enum Clearing: Dependency.Key {
            static var liveValue: Client {
                __DependencyContext.root.clear()
                return Client("cleared")
            }
        }

        enum Nested: Dependency.Key {
            @TaskLocal static var other: __DependencyContext.Root?

            static var liveValue: String {
                guard let root = other else { return "plain" }
                return $other.withValue(nil) {
                    __DependencyContext.$root.withValue(root) { "nested " + __Dependency.Scope[Nested.self] }
                }
            }
        }

        static func root<T>(_ operation: () throws -> T) rethrows -> T {
            try __DependencyContext.$root.withValue(__DependencyContext.Root(), operation: operation)
        }
    }
}

extension `Dependency Tests`.`A root keeps defaults`.Unique {
    enum Counted: Dependency.Key {
        static let evaluations = Atomic<Int>(0)

        static var liveValue: `Dependency Tests`.`A root keeps defaults`.Unique { made(1) }
        static var testValue: `Dependency Tests`.`A root keeps defaults`.Unique { made(2) }
        static var previewValue: `Dependency Tests`.`A root keeps defaults`.Unique { made(3) }

        static func made(_ id: Int) -> `Dependency Tests`.`A root keeps defaults`.Unique {
            evaluations.add(1, ordering: .sequentiallyConsistent)
            return `Dependency Tests`.`A root keeps defaults`.Unique(id: id)
        }
    }
}

extension `Dependency Tests`.`A root keeps defaults` {
    @Test
    func `Escaped values carry the root they were captured in`() {
        let escaped = Self.root {
            prepareDependencies { $0[Name.self] = "prepared in the root" }
            return withEscapedDependencies { $0 }
        }

        #expect(__Dependency.Scope[Name.self] == "live")
        #expect(escaped.yield { __Dependency.Scope[Name.self] } == "prepared in the root")
    }

    @Test
    func `A captured scope carries the root it was captured in`() {
        let captured = Self.root {
            prepareDependencies { $0[Name.self] = "prepared in the root" }
            return __Dependency.Scope.Captured()
        }

        #expect(captured.run { __Dependency.Scope[Name.self] } == "prepared in the root")
    }

    @Test
    func `Values read from the current scope follow the root they are used in`() {
        let values = Self.root {
            prepareDependencies { $0[Name.self] = "prepared in the first root" }
            return __Dependency.Scope.current
        }
        let read = Self.root {
            prepareDependencies { $0[Name.self] = "prepared in the second root" }
            return __Dependency.Scope.with({ $0 = values }, operation: { __Dependency.Scope[Name.self] })
        }

        #expect(read == "prepared in the second root")
    }
}

extension `Dependency Tests`.`A root keeps defaults` {
    @Test
    func `A default read twice in a root is one value`() {
        Self.root {
            let first = __Dependency.Scope[Service.self]
            let second = __Dependency.Scope[Service.self]
            @Dependency(Service.self) var wrapped
            let values = __Dependency.Values()

            #expect(first === second)
            #expect(wrapped === first)
            #expect(values[Service.self] === first)
        }
    }

    @Test
    func `Values read the default kept in the root they carry, not in the one they are read in`() {
        let (carried, kept) = Self.root { (__Dependency.Scope.Captured().values, __Dependency.Scope[Service.self]) }
        Self.root {
            let here = __Dependency.Scope[Service.self]

            #expect(carried[Service.self] === kept)
            #expect(__Dependency.Values()[Service.self] === here)
            #expect(here !== kept)
        }
    }

    @Test
    func `Values read the default kept for their own mode`() {
        Self.root {
            let live = __Dependency.Scope[Service.self]
            var values = __Dependency.Values.test
            let test = values[Service.self]

            #expect(test.name == "test")
            #expect(values[Service.self] === test)
            values.mode = .live
            #expect(values[Service.self] === live)
            values.mode = nil
            #expect(values[Service.self] === live)
        }
    }

    @Test
    func `Values evaluate a default in a scope of their own`() {
        Self.root {
            var values = __Dependency.Values()
            values[Name.self] = "of the values"
            let greeting = __Dependency.Scope.with({ $0[Name.self] = "of the scope" }, operation: { values[Greeting.self] })

            #expect(greeting.name == "hello of the values")
            #expect(__Dependency.Scope[Greeting.self] === greeting)
        }
    }

    @Test
    func `Values read a prepared value before a kept default, the innermost preparation first`() {
        Self.root {
            let values = __Dependency.Values()
            #expect(values[Prepared.self].name == "live")
            prepareDependencies { $0[Prepared.self] = Client("in the root") }
            #expect(values[Prepared.self].name == "in the root")
            let innermost = prepareDependencies {
                $0.set(Prepared.self, value: Client("in the preparation"))
            } operation: {
                values[Prepared.self].name
            }
            #expect(innermost == "in the preparation")
        }
    }

    @Test
    func `A scope inside a carried root goes back to the root around it`() {
        let carried = Self.root { __Dependency.Scope.Captured() }
        Self.root {
            let around = __DependencyContext.root
            let inner = carried.run {
                (__DependencyContext.root, __Dependency.Scope.with { __DependencyContext.root })
            }

            #expect(inner.0 !== around)
            #expect(inner.1 === inner.0)
            #expect(__DependencyContext.root === around)
        }
    }

    @Test
    func `A scope that sets another key reads the same kept default`() {
        Self.root {
            let outer = __Dependency.Scope[Service.self]
            let inner = __Dependency.Scope.with({ $0[Name.self] = "scoped" }, operation: { __Dependency.Scope[Service.self] })

            #expect(inner === outer)
        }
    }

    @Test
    func `A fresh root starts with no kept default`() {
        let first = Self.root { __Dependency.Scope[Service.self] }
        let second = Self.root { __Dependency.Scope[Service.self] }

        #expect(first !== second)
    }

    @Test
    func `Clearing a root makes the next read evaluate the default again`() {
        Self.root {
            let before = __Dependency.Scope[Service.self]
            __DependencyContext.root.clear()
            let after = __Dependency.Scope[Service.self]

            #expect(before !== after)
            #expect(after === __Dependency.Scope[Service.self])
        }
    }

    @Test
    func `Clearing a root drops its prepared values`() {
        Self.root {
            let prepared = Client("prepared")
            prepareDependencies { $0[Prepared.self] = prepared }
            __DependencyContext.root.clear()

            #expect(__Dependency.Scope[Prepared.self] !== prepared)
            #expect(__Dependency.Scope[Prepared.self].name == "live")
        }
    }

    @Test
    func `A prepared value that a root drops can read a dependency as it goes`() {
        let log = Log()
        Self.root {
            prepareDependencies { $0[Held.self] = Reader(log) }
            prepareDependencies { $0[Held.self] = Reader(log) }
            #expect(log.all == ["live"])
            __DependencyContext.root.clear()
        }

        #expect(log.all == ["live", "live"])
    }

    @Test
    func `A default that a root drops can read a dependency as it goes`() {
        let log = Log()
        Self.root {
            Held.$log.withValue(log) { _ = __Dependency.Scope[Held.self] }
            #expect(log.all.isEmpty)
            __DependencyContext.root.clear()
        }

        #expect(log.all == ["live"])
    }

    @Test(.hang)
    func `A task that a default starts can read the default`() async {
        for _ in 0..<200 {
            let reader = Self.root { __Dependency.Scope[Handed.self] }
            #expect(await reader.value == "read")
        }
    }

    @Test
    func `A default that clears its root while it is evaluated is kept`() {
        Self.root {
            let first = __Dependency.Scope[Clearing.self]
            #expect(__Dependency.Scope[Clearing.self] === first)
        }
    }

    @Test
    func `A non-copyable value prepared on a root wins over the default`() {
        Self.root {
            prepareDependencies { $0.set(Unique.Counted.self, Unique(id: 9)) }
            #expect(__Dependency.Scope.peek(Unique.Counted.self) { $0.id } == 9)
        }
    }

    @Test
    func `A default can read its own key in another root`() {
        let read = Self.root {
            Nested.$other.withValue(__DependencyContext.Root()) { __Dependency.Scope[Nested.self] }
        }

        #expect(read == "nested plain")
    }

    @Test
    func `A default is kept per mode`() {
        Self.root {
            let live = __Dependency.Scope[Service.self]
            let test = __Dependency.Scope.with(mode: .test) { __Dependency.Scope[Service.self] }
            let testAgain = __Dependency.Scope.with(mode: .test) { __Dependency.Scope[Service.self] }

            #expect(live.name == "live")
            #expect(test.name == "test")
            #expect(test === testAgain)
            #expect(live === __Dependency.Scope[Service.self])
        }
    }

    @Test
    func `A default that reads another key is kept with what its first reader saw`() {
        Self.root {
            let first = __Dependency.Scope.with({ $0[Name.self] = "first" }, operation: { __Dependency.Scope[Greeting.self] })
            let second = __Dependency.Scope.with({ $0[Name.self] = "second" }, operation: { __Dependency.Scope[Greeting.self] })

            #expect(first.name == "hello first")
            #expect(second === first)
        }
    }

    @Test
    func `A value set in a scope wins over a kept default`() {
        Self.root {
            let kept = __Dependency.Scope[Service.self]
            let override = Client("override")
            let scoped = __Dependency.Scope.with({ $0[Service.self] = override }, operation: { __Dependency.Scope[Service.self] })

            #expect(scoped === override)
            #expect(__Dependency.Scope[Service.self] === kept)
        }
    }

    @Test
    func `A prepared value wins over a kept default, read through the scope and the wrapper`() {
        Self.root {
            let kept = __Dependency.Scope[Prepared.self]
            let prepared = Client("prepared")
            prepareDependencies { $0[Prepared.self] = prepared }
            @Dependency(Prepared.self) var wrapped

            #expect(kept !== prepared)
            #expect(__Dependency.Scope[Prepared.self] === prepared)
            #expect(wrapped === prepared)
        }
    }

    @Test(.hang)
    func `Readers at the same time evaluate a default once`() async {
        let root = __DependencyContext.Root()
        let clients = await __DependencyContext.$root.withValue(root) {
            await withTaskGroup(of: Client.self) { group in
                for _ in 0..<64 {
                    group.addTask { __Dependency.Scope[Counted.self] }
                }
                var clients: [Client] = []
                for await client in group { clients.append(client) }
                return clients
            }
        }

        #expect(Counted.evaluations.load(ordering: .sequentiallyConsistent) == 1)
        #expect(clients.allSatisfy { $0 === clients[0] })
    }
}

extension `Dependency Tests`.`A root keeps defaults` {
    @Test
    func `Peeking at a copyable default lends the kept value`() {
        Self.root {
            let kept = __Dependency.Scope[Service.self]
            let peeked = __Dependency.Scope.peek(Service.self) { $0 }

            #expect(peeked === kept)
        }
    }

    // TRACKING: rule-codes/toolchain-issues#28. When Swift can box a non-copyable static var, the root keeps this
    // default and this test expects one evaluation.
    @Test
    func `A non-copyable default is evaluated on each read`() {
        Self.root {
            let before = Unique.Counted.evaluations.load(ordering: .sequentiallyConsistent)
            let first = __Dependency.Scope.peek(Unique.Counted.self) { $0.id }
            let second = __Dependency.Scope.peek(Unique.Counted.self) { $0.id }

            #expect(first == 1)
            #expect(second == 1)
            #expect(Unique.Counted.evaluations.load(ordering: .sequentiallyConsistent) - before == 2)
        }
    }
}

extension `Dependency Tests` {
    @Suite
    struct `A root has a mode` {
        enum Label: Dependency.Key {
            static var liveValue: String { "live" }
            static var testValue: String { "test" }
        }

        @Test
        func `outside any scope the mode is the root's`() {
            __DependencyContext.$root.withValue(__DependencyContext.Root(mode: .test)) {
                #expect(__Dependency.Scope.mode == .test)
                #expect(__Dependency.Scope[Label.self] == "test")
            }
        }

        @Test
        func `a root is in live mode unless it is given one`() {
            __DependencyContext.$root.withValue(__DependencyContext.Root()) {
                #expect(__Dependency.Scope.mode == .live)
                #expect(__Dependency.Scope[Label.self] == "live")
            }
        }

        @Test
        func `a scope that sets a mode wins over the root's`() {
            __DependencyContext.$root.withValue(__DependencyContext.Root(mode: .test)) {
                __Dependency.Scope.with(mode: .live) {
                    #expect(__Dependency.Scope.mode == .live)
                    #expect(__Dependency.Scope[Label.self] == "live")
                }
            }
        }
    }
}
