import Testing

@testable import Dependency

extension __Dependency.Scope {
    @Suite
    struct Test {
        @Suite struct Unit {}
        @Suite struct `Edge Case` {}
        @Suite struct Integration {}
        @Suite(.serialized) struct Performance {}
    }
}

extension __Dependency.Scope.Test.Unit {
    @Test(.timeLimit(.minutes(1)))
    func `Context scoped override`() async throws {

        let defaultAPI = Dependency.Scope.current[Fixture.API.self]
        let defaultResult = try await defaultAPI.fetch(id: 1)
        #expect(defaultResult == "Live result for 1")

        try await Dependency.Scope.with { values in
            values[Fixture.API.self] = Fixture.API(
                fetch: { id in "Scoped result for \(id)" },
                update: { _, _ in }
            )
        } operation: {
            let scopedAPI = Dependency.Scope.current[Fixture.API.self]
            let scopedResult = try await scopedAPI.fetch(id: 1)
            #expect(scopedResult == "Scoped result for 1")
        }

        let afterAPI = Dependency.Scope.current[Fixture.API.self]
        let afterResult = try await afterAPI.fetch(id: 1)
        #expect(afterResult == "Live result for 1")
    }

    @Test(.timeLimit(.minutes(1)))
    func `Test context provides testValue`() async throws {
        try await Dependency.Scope.with(mode: .test) {

            let api = Dependency.Scope[Fixture.API.self]
            let result = try await api.fetch(id: 1)
            #expect(result == "Test result for 1")
        }
    }

    @Test(.timeLimit(.minutes(1)))
    func `Current returns default values outside scope`() async throws {
        let api = Dependency.Scope.current[Fixture.API.self]
        let result = try await api.fetch(id: 1)
        #expect(result == "Live result for 1")
    }

    @Test
    func `withValue resolves noncopyable from current context`() {
        let id = Dependency.Scope.peek(Fixture.Unique.Provider.self) { value in
            value.id
        }
        #expect(id == 1)
    }

    @Test
    func `withValue respects test mode`() {
        Dependency.Scope.with(mode: .test) {
            let id = Dependency.Scope.peek(Fixture.Unique.Provider.self) { value in
                value.id
            }
            #expect(id == 99)
        }
    }

    @Test
    func `withValue respects preview mode`() {
        Dependency.Scope.with(mode: .preview) {
            let id = Dependency.Scope.peek(Fixture.Unique.Provider.self) { value in
                value.id
            }
            #expect(id == 50)
        }
    }

    @Test
    func `Resolution stack accepts a noncopyable nonescapable witness value`() {
        let result = __Dependency.Resolution.Stack.push(
            Fixture.Scoped.Provider.self,
            mode: .live
        ) {
            .success(__Dependency.Resolution.Stack.current)
        }

        switch result {
        case .success(let stack):
            #expect(stack.keys.count == 1)

        case .failure(let error):
            Issue.record("Expected a pushed resolution stack, got \(error)")
        }
    }

    @Test(.timeLimit(.minutes(1)))
    func `Copyable Context subscript still works`() async throws {
        let api = Dependency.Scope[Fixture.API.self]
        let result = try await api.fetch(id: 1)
        #expect(result == "Live result for 1")
    }

    @Test(.timeLimit(.minutes(1)))
    func `Copyable Context value still works`() async throws {
        let result = Dependency.Scope.value(Fixture.API.self)
        switch result {
        case .success(let api):
            let fetchResult = try await api.fetch(id: 1)
            #expect(fetchResult == "Live result for 1")

        case .failure:
            Issue.record("Expected success")
        }
    }
}

extension __Dependency.Scope.Test.`Edge Case` {
    @Test(.timeLimit(.minutes(1)))
    func `Nested scopes override correctly`() async throws {
        try await Dependency.Scope.with { values in
            values[Fixture.API.self] = Fixture.API(
                fetch: { _ in "Outer" },
                update: { _, _ in }
            )
        } operation: {
            let outer = Dependency.Scope.current[Fixture.API.self]
            let outerResult = try await outer.fetch(id: 1)
            #expect(outerResult == "Outer")

            try await Dependency.Scope.with { values in
                values[Fixture.API.self] = Fixture.API(
                    fetch: { _ in "Inner" },
                    update: { _, _ in }
                )
            } operation: {
                let inner = Dependency.Scope.current[Fixture.API.self]
                let innerResult = try await inner.fetch(id: 1)
                #expect(innerResult == "Inner")
            }

            let afterInner = Dependency.Scope.current[Fixture.API.self]
            let afterInnerResult = try await afterInner.fetch(id: 1)
            #expect(afterInnerResult == "Outer")
        }
    }

    @Test(.timeLimit(.minutes(1)))
    func `Empty modification preserves values`() async throws {
        try await Dependency.Scope.with { _ in

        } operation: {
            let api = Dependency.Scope.current[Fixture.API.self]
            let result = try await api.fetch(id: 1)
            #expect(result == "Live result for 1")
        }
    }

    @Test(.timeLimit(.minutes(1)))
    func `Test context with additional overrides`() async throws {
        try await Dependency.Scope.with(mode: .test) { values in
            values[Fixture.API.self] = Fixture.API(
                fetch: { _ in "Custom in test" },
                update: { _, _ in }
            )
        } operation: {
            let api = Dependency.Scope.current[Fixture.API.self]
            let result = try await api.fetch(id: 1)
            #expect(result == "Custom in test")
        }
    }
}

extension __Dependency.Scope.Test.Unit {
    @Test(.timeLimit(.minutes(1)))
    func `Values read through current respect test mode`() async throws {
        try await Dependency.Scope.with(mode: .test) {
            let api = Dependency.Scope.current[Fixture.API.self]
            let result = try await api.fetch(id: 1)
            #expect(result == "Test result for 1")
        }
    }

    @Test(.timeLimit(.minutes(1)))
    func `A prepared value resolves through the context`() async throws {
        let prepared = Fixture.API(
            fetch: { id in "Prepared result for \(id)" },
            update: { _, _ in }
        )

        try await Dependency.Preparation.with { store in
            store.set(Fixture.API.self, value: prepared)
        } operation: {
            let subscripted = try await Dependency.Scope[Fixture.API.self].fetch(id: 1)
            #expect(subscripted == "Prepared result for 1")

            let current = try await Dependency.Scope.current[Fixture.API.self].fetch(id: 2)
            #expect(current == "Prepared result for 2")
        }
    }

    @Test(.timeLimit(.minutes(1)))
    func `A scoped override wins over a prepared value`() async throws {
        let prepared = Fixture.API(
            fetch: { _ in "Prepared" },
            update: { _, _ in }
        )

        try await Dependency.Preparation.with { store in
            store.set(Fixture.API.self, value: prepared)
        } operation: {
            try await Dependency.Scope.with { values in
                values[Fixture.API.self] = Fixture.API(
                    fetch: { _ in "Scoped" },
                    update: { _, _ in }
                )
            } operation: {
                let result = try await Dependency.Scope[Fixture.API.self].fetch(id: 1)
                #expect(result == "Scoped")
            }
        }
    }

    @Test
    func `The nonescapable withValue overload reads the default, not a scope override`() {
        Dependency.Scope.with { values in
            values.set(Fixture.Unique.Provider.self, Fixture.Unique(id: 42))
        } operation: {
            let overridden = Dependency.Scope.peek(Fixture.Unique.Provider.self) { $0.id }
            let generic = Dependency.Scope.identifier(of: Fixture.Unique.Provider.self)
            #expect(overridden == 42)
            #expect(generic == 1)
        }
    }
}

extension __Dependency.Scope {
    protocol Identified: ~Copyable, ~Escapable {
        var id: Int { get }
    }

    static func identifier<K: Dependency.Key>(of key: K.Type) -> Int
    where K.Value: Identified & ~Copyable & ~Escapable {
        Dependency.Scope.peek(key) { $0.id }
    }
}

extension Fixture.Unique: __Dependency.Scope.Identified {}

extension __Dependency.Scope.Test.Integration {
    @Test
    func `Synchronous with operation works`() throws {
        let result = Dependency.Scope.with { values in
            values[Fixture.API.self] = Fixture.API(
                fetch: { _ in "Sync" },
                update: { _, _ in }
            )
        } operation: {
            "completed"
        }
        #expect(result == "completed")
    }

    @Test(.timeLimit(.minutes(1)))
    func `Async operation preserves context across await`() async throws {
        try await Dependency.Scope.with { values in
            values[Fixture.API.self] = Fixture.API(
                fetch: { _ in "Async context" },
                update: { _, _ in }
            )
        } operation: {

            let api1 = Dependency.Scope.current[Fixture.API.self]
            let result1 = try await api1.fetch(id: 1)
            #expect(result1 == "Async context")

            await Task {}.value

            let api2 = Dependency.Scope.current[Fixture.API.self]
            let result2 = try await api2.fetch(id: 2)
            #expect(result2 == "Async context")
        }
    }

    @Test
    func `Context scope with noncopyable override via set`() {
        Dependency.Scope.with { values in
            values.set(Fixture.Unique.Provider.self, Fixture.Unique(id: 42))
        } operation: {
            let id = Dependency.Scope.peek(Fixture.Unique.Provider.self) { value in
                value.id
            }
            #expect(id == 42)
        }
    }

    @Test
    func `Nested context scopes with noncopyable override`() {
        Dependency.Scope.with { values in
            values.set(Fixture.Unique.Provider.self, Fixture.Unique(id: 10))
        } operation: {
            let outer = Dependency.Scope.peek(Fixture.Unique.Provider.self) { $0.id }
            #expect(outer == 10)

            Dependency.Scope.with { values in
                values.set(Fixture.Unique.Provider.self, Fixture.Unique(id: 20))
            } operation: {
                let inner = Dependency.Scope.peek(Fixture.Unique.Provider.self) { $0.id }
                #expect(inner == 20)
            }

            let restored = Dependency.Scope.peek(Fixture.Unique.Provider.self) { $0.id }
            #expect(restored == 10)
        }
    }

    @Test
    func `Test mode with noncopyable key resolves testValue`() {
        Dependency.Scope.with(mode: .test) {
            let id = Dependency.Scope.peek(Fixture.Unique.Provider.self) { $0.id }
            #expect(id == 99)
        }
    }

    @Test
    func `Preview mode with noncopyable key resolves previewValue`() {
        Dependency.Scope.with(mode: .preview) {
            let id = Dependency.Scope.peek(Fixture.Unique.Provider.self) { $0.id }
            #expect(id == 50)
        }
    }

    @Test
    func `Mode override combined with explicit set`() {
        Dependency.Scope.with(mode: .test) { values in
            values.set(Fixture.Unique.Provider.self, Fixture.Unique(id: 42))
        } operation: {
            let id = Dependency.Scope.peek(Fixture.Unique.Provider.self) { $0.id }
            #expect(id == 42)
        }
    }

    @Test(.timeLimit(.minutes(1)))
    func `Copyable and noncopyable keys coexist in same context`() async throws {
        try await Dependency.Scope.with { values in
            values[Fixture.API.self] = Fixture.API(
                fetch: { id in "Custom \(id)" },
                update: { _, _ in }
            )
            values.set(Fixture.Unique.Provider.self, Fixture.Unique(id: 42))
        } operation: {

            let api = Dependency.Scope[Fixture.API.self]
            let fetchResult = try await api.fetch(id: 1)
            #expect(fetchResult == "Custom 1")

            let handleId = Dependency.Scope.peek(Fixture.Unique.Provider.self) { $0.id }
            #expect(handleId == 42)
        }
    }
}

extension __Dependency.Scope.Test.Performance {
    @Test
    func `Scoped override overhead`() {

        for _ in 0..<10 {
            _ = Dependency.Scope.with { _ in
            } operation: {
                42
            }
        }

        for _ in 0..<100 {
            _ = Dependency.Scope.with { _ in
            } operation: {
                42
            }
        }
    }

    @Test
    func `Current access`() {

        for _ in 0..<100 {
            _ = Dependency.Scope.current[Fixture.API.self]
        }

        for _ in 0..<1000 {
            _ = Dependency.Scope.current[Fixture.API.self]
        }
    }

    @Test
    func `Context withValue noncopyable`() {

        for _ in 0..<100 {
            Dependency.Scope.peek(Fixture.Unique.Provider.self) { _ in }
        }

        for _ in 0..<1000 {
            Dependency.Scope.peek(Fixture.Unique.Provider.self) { _ in }
        }
    }
}
