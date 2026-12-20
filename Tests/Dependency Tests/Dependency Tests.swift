import Testing

@testable import Dependency

extension `Dependency Tests` {
    @Suite struct Test {
        @Suite struct Unit {}
        @Suite struct `Edge Case` {}
        @Suite struct Integration {}
    }
}

private struct DependencyConsumer: Sendable {
    @Dependency(\.simple) var simple
    @Dependency(\.api) var api
}

extension DependencyConsumer {
    func getSimple() -> String {
        simple
    }

    func fetchFromAPI(id: Int) async throws(API.Failure) -> String {
        try await api.fetch(id: id)
    }
}

extension `Dependency Tests`.Test.Unit {
    @Test
    func `Property wrapper accesses current context value`() throws {
        let consumer = DependencyConsumer()

        withDependencies {
            $0.simple = "wrapped-value"
        } operation: {
            let value = consumer.getSimple()
            #expect(value == "wrapped-value")
        }
    }

    @Test
    func `Property wrapper uses default when not overridden`() {
        let consumer = DependencyConsumer()
        let value = consumer.getSimple()
        #expect(value == "live")
    }
}

extension `Dependency Tests`.Test.`Edge Case` {
    @Test
    func `Property wrapper reflects scope changes`() throws {
        let consumer = DependencyConsumer()

        #expect(consumer.getSimple() == "live")

        withDependencies {
            $0.simple = "scoped"
        } operation: {

            #expect(consumer.getSimple() == "scoped")
        }

        #expect(consumer.getSimple() == "live")
    }

    @Test(.timeLimit(.minutes(1)))
    func `Multiple property wrappers work independently`() async throws {
        let consumer = DependencyConsumer()

        try await withDependencies {
            $0.simple = "simple-override"
            $0.api = API(
                fetch: { id in "api-override-\(id)" },
                update: { _, _ in }
            )
        } operation: {
            #expect(consumer.getSimple() == "simple-override")
            let apiResult = try await consumer.fetchFromAPI(id: 42)
            #expect(apiResult == "api-override-42")
        }
    }
}

extension `Dependency Tests`.Test.Integration {
    @Test
    func `Property wrapper works with nested scopes`() throws {
        let consumer = DependencyConsumer()

        withDependencies {
            $0.simple = "outer"
        } operation: {
            #expect(consumer.getSimple() == "outer")

            withDependencies {
                $0.simple = "inner"
            } operation: {
                #expect(consumer.getSimple() == "inner")
            }

            #expect(consumer.getSimple() == "outer")
        }
    }

    @Test(.timeLimit(.minutes(1)))
    func `Property wrapper preserves context across await`() async throws {
        let consumer = DependencyConsumer()

        try await withDependencies {
            $0.api = API(
                fetch: { id in "async-result-\(id)" },
                update: { _, _ in }
            )
        } operation: {
            let result1 = try await consumer.fetchFromAPI(id: 1)
            #expect(result1 == "async-result-1")

            await Elsewhere().visit()

            let result2 = try await consumer.fetchFromAPI(id: 2)
            #expect(result2 == "async-result-2")
        }
    }
}

extension `Dependency Tests`.Test.`Edge Case` {
    struct L1Consumer: Sendable {
        @Dependency(\.l1Only) var value
    }

    @Test
    func `A dependency on an L1 key keeps the value in scope where it was created`() {
        let consumer = withDependencies {
            $0[Lower.self] = "created"
        } operation: {
            L1Consumer()
        }
        #expect(consumer.value == "created")
    }
}

extension `Dependency Tests`.Test.`Edge Case` {
    struct Consumer: Sendable {
        @Dependency(Trial.self) var value
    }

    @Test
    func `A dependency by a key with only a test value reads that value and its override`() {
        #expect(withDependencies(mode: .test) { Consumer().value } == 7)
        let consumer = withDependencies {
            $0[Trial.self] = 3
        } operation: {
            Consumer()
        }
        #expect(consumer.value == 3)
    }
}

extension __Dependency.Values {
    fileprivate var l1Only: String {
        get { self[Lower.self] }
        set { self[Lower.self] = newValue }
    }
}

extension `Dependency Tests`.Test.Unit {
    @Test(.timeLimit(.minutes(1)))
    func `A held Sendable key path reads the dependency`() {
        func read(_ path: some KeyPath<Dependency<Never>.Values, String> & Sendable) -> String {
            Dependency(path).wrappedValue
        }
        withDependencies {
            $0.simple = "held"
        } operation: {
            let path = \Dependency<Never>.Values.simple
            #expect(read(path) == "held")
        }
    }
}
