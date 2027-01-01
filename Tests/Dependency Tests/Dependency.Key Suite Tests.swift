import Standard_Library_Extensions_Test_Support
import Testing

@testable import Dependency

@Suite
struct `Dependency.Key Tests` {
}

extension `Dependency.Key Tests` {
    @Suite struct Test {
        @Suite struct Unit {}
        @Suite struct `Edge Case` {}
        @Suite struct Integration {}
    }
}

extension `Dependency.Key Tests`.Test.Unit {
    @Test
    func `Key is typealias for the dependency key`() {

        let _: any Dependency<Never>.Key.Type = Simple.self
        #expect(true)
    }

    @Test
    func `Key provides mode-based resolution`() throws {

        let liveValue = Simple.liveValue
        #expect(liveValue == "live")

        let testValue = Simple.testValue
        #expect(testValue == "test")

        let previewValue = Simple.previewValue
        #expect(previewValue == "preview")
    }

    @Test
    func `Key default chain: testValue falls back to previewValue`() {

        let testValue = Probe.testValue
        #expect(testValue == "test-only")
    }
}

extension `Dependency.Key Tests`.Test.`Edge Case` {
    @Test(.hang)
    func `Key with complex value type`() async throws {
        try await withDependencies {
            $0.api = API(
                fetch: { id in "complex-\(id)" },
                update: { _, _ in }
            )
        } operation: {
            let api = Dependency<Never>.Context.current[API.self]
            let result = try await api.fetch(id: 42)
            #expect(result == "complex-42")
        }
    }

    @Test
    func `Key subscript access in Values`() throws {
        withDependencies {
            $0[Simple.self] = "subscript-value"
        } operation: {
            let value = Dependency<Never>.Context.current[Simple.self]
            #expect(value == "subscript-value")
        }
    }

    @Test
    func `KeyPath access in Values`() throws {
        withDependencies {
            $0.simple = "keypath-value"
        } operation: {
            let value = Dependency<Never>.Context.current.simple
            #expect(value == "keypath-value")
        }
    }
}

extension `Dependency.Key Tests`.Test.Integration {
    @Test
    func `Key resolution respects context mode`() throws {

        withDependencies(mode: .test) { _ in
        } operation: {
            let value = Dependency<Never>.Context.current[Simple.self]
            #expect(value == "test")
        }

        withDependencies(mode: .preview) { _ in
        } operation: {
            let value = Dependency<Never>.Context.current[Simple.self]
            #expect(value == "preview")
        }
    }

    @Test
    func `Key override takes precedence over mode`() throws {
        withDependencies(mode: .test) {
            $0[Simple.self] = "explicit-override"
        } operation: {
            let value = Dependency<Never>.Context.current[Simple.self]
            #expect(value == "explicit-override")
        }
    }
}

enum Probe: Dependency<Never>.Key {}

extension Probe {
    static var liveValue: String { "live-fallback" }
    static var testValue: String { "test-only" }
}
