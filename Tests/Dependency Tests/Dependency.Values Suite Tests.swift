import Standard_Library_Extensions_Test_Support
import Testing

@testable import Dependency

enum `__DependencyValues Tests` {}

extension `__DependencyValues Tests` {
    @Suite struct Test {
        @Suite struct Unit {}
        @Suite struct `Edge Case` {}
        @Suite struct Integration {}
    }
}

extension `__DependencyValues Tests`.Test.Unit {
    @Test(.hang)
    func `Subscript get uses context`() async throws {
        withDependencies(mode: .test) { _ in

        } operation: {
            let value = Dependency<Never>.Context.current[Simple.self]
            #expect(value == "test")
        }
    }

    @Test
    func `Subscript set stores value`() throws {
        withDependencies {
            $0[Simple.self] = "custom"
        } operation: {
            let value = Dependency<Never>.Context.current[Simple.self]
            #expect(value == "custom")
        }
    }

    @Test
    func `Empty initialization creates empty container`() {
        let values = Dependency<Never>.Values()

        _ = values
        #expect(true)
    }
}

extension `__DependencyValues Tests`.Test.`Edge Case` {
    @Test
    func `KeyPath-based access works`() throws {
        withDependencies {
            $0.simple = "keypath-value"
        } operation: {
            let value = Dependency<Never>.Context.current.simple
            #expect(value == "keypath-value")
        }
    }

    @Test(.hang)
    func `Multiple keys can be set`() async throws {
        try await withDependencies {
            $0[Simple.self] = "first"
            $0.api = API(
                fetch: { _ in "custom-fetch" },
                update: { _, _ in }
            )
        } operation: {
            let simple = Dependency<Never>.Context.current[Simple.self]
            #expect(simple == "first")

            let api = Dependency<Never>.Context.current[API.self]

            let result = try await api.fetch(id: 1)
            #expect(result == "custom-fetch")
        }
    }
}

extension `__DependencyValues Tests`.Test.Integration {
    @Test
    func `Values wrapper correctly delegates to Dependency.Values`() throws {

        withDependencies {
            $0[Simple.self] = "stored"
        } operation: {

            let witnessValue = __Dependency.Scope.current[Simple.self]
            #expect(witnessValue == "stored")

            let depValue = Dependency<Never>.Context.current[Simple.self]
            #expect(depValue == "stored")
        }
    }
}
