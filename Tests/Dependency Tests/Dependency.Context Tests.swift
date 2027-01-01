import Standard_Library_Extensions_Test_Support
import Testing

@testable import Dependency

enum `__DependencyContext Tests` {}

extension `__DependencyContext Tests` {
    @Suite struct Test {
        @Suite struct Unit {}
        @Suite struct `Edge Case` {}
        @Suite struct Integration {}
    }
}

extension `__DependencyContext Tests`.Test.Unit {
    @Test(.hang)
    func `Current returns default values outside scope`() async throws {
        let value = Dependency<Never>.Context.current[Simple.self]

        #expect(value == "live")
    }

    @Test
    func `Mode defaults to live outside scope`() {
        let mode = Dependency<Never>.Context.mode
        #expect(mode == .live)
    }
}

extension `__DependencyContext Tests`.Test.`Edge Case` {
    @Test
    func `Context tracks mode changes through withDependencies`() throws {

        #expect(Dependency<Never>.Context.mode == .live)

        withDependencies(mode: .test) { _ in

        } operation: {

            #expect(Dependency<Never>.Context.mode == .test)
        }

        #expect(Dependency<Never>.Context.mode == .live)
    }
}

extension `__DependencyContext Tests`.Test.Integration {
    @Test(.hang)
    func `Context delegates to Dependency.Scope`() async throws {

        __Dependency.Scope.with { values in
            values[Simple.self] = "witness-override"
        } operation: {
            let depValue = Dependency<Never>.Context.current[Simple.self]
            #expect(depValue == "witness-override")
        }
    }

    @Test
    func `Context surfaces L1-only override pushed by withDependencies`() throws {
        withDependencies {
            $0[Lower.self] = "l1-round-trip"
        } operation: {
            let value = Dependency<Never>.Context.current[Lower.self]
            #expect(value == "l1-round-trip")
        }
    }

    @Test
    func `Context falls back to L1-only key's testValue in test mode with no override`() throws {
        withDependencies(mode: .test) { _ in

        } operation: {
            let value = Dependency<Never>.Context.current[Lower.self]
            #expect(value == "l1-test")
        }
    }
}
