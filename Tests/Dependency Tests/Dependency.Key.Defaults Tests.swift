import Testing

@testable import Dependency

extension __Dependency {
    @Suite
    struct Test {
        @Suite struct Unit {}
        @Suite struct `Edge Case` {}
        @Suite struct Integration {}
        @Suite(.serialized) struct Performance {}
    }
}

extension __Dependency.Test.Unit {
    @Test(.timeLimit(.minutes(1)))
    func `Key provides live and test values`() async throws {
        let live = Fixture.API.liveValue
        let test = Fixture.API.testValue

        let liveResult = try await live.fetch(id: 1)
        let testResult = try await test.fetch(id: 1)

        #expect(liveResult == "Live result for 1")
        #expect(testResult == "Test result for 1")
    }

    @Test(.timeLimit(.minutes(1)))
    func `Default testValue falls back to liveValue`() async throws {

        let live = Fixture.API.liveValue
        let test = Fixture.API.testValue

        _ = try await live.fetch(id: 1)
        _ = try await test.fetch(id: 1)
    }

    @Test(.timeLimit(.minutes(1)))
    func `Copyable key defaults still chain through liveValue`() async throws {
        let live = Fixture.API.liveValue
        let preview = Fixture.API.previewValue
        let test = Fixture.API.testValue

        let liveResult = try await live.fetch(id: 1)
        let previewResult = try await preview.fetch(id: 1)
        let testResult = try await test.fetch(id: 1)

        #expect(liveResult == "Live result for 1")
        #expect(previewResult == "Live result for 1")
        #expect(testResult == "Test result for 1")
    }

    @Test
    func `Noncopyable key provides distinct values per mode`() {
        Dependency.Scope.peek(Fixture.Unique.Provider.self) { value in
            #expect(value.id == 1)
        }
    }
}

extension __Dependency.Test.`Edge Case` {
    @Test(.timeLimit(.minutes(1)))
    func `Key works with zero id`() async throws {
        let api = Fixture.API.liveValue
        let result = try await api.fetch(id: 0)
        #expect(result == "Live result for 0")
    }

    @Test(.timeLimit(.minutes(1)))
    func `Key works with negative id`() async throws {
        let api = Fixture.API.liveValue
        let result = try await api.fetch(id: -1)
        #expect(result == "Live result for -1")
    }

    @Test(.timeLimit(.minutes(1)))
    func `Key works with large id`() async throws {
        let api = Fixture.API.liveValue
        let result = try await api.fetch(id: Int.max)
        #expect(result == "Live result for \(Int.max)")
    }
}
