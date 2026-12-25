import Testing

@testable import Dependency

extension __Dependency.Values {
    @Suite
    struct Test {
        @Suite struct Unit {}
        @Suite struct `Edge Case` {}
        @Suite struct Integration {}
        @Suite(.serialized) struct Performance {}
    }
}

extension __Dependency.Values.Test.Unit {
    @Test(.timeLimit(.minutes(1)))
    func `Values container stores and retrieves witnesses`() async throws {
        var values = __Dependency.Values()

        let initial = values[Fixture.API.self]
        let initialResult = try await initial.fetch(id: 1)
        #expect(initialResult == "Live result for 1")

        values[Fixture.API.self] = Fixture.API(
            fetch: { id in "Custom result for \(id)" },
            update: { _, _ in }
        )

        let custom = values[Fixture.API.self]
        let customResult = try await custom.fetch(id: 1)
        #expect(customResult == "Custom result for 1")
    }

    @Test(.timeLimit(.minutes(1)))
    func `Test mode returns testValue by default`() async throws {

        let api = Dependency.Scope.with(mode: .test) {
            Dependency.Scope[Fixture.API.self]
        }
        let result = try await api.fetch(id: 1)
        #expect(result == "Test result for 1")
    }

    @Test(.timeLimit(.minutes(1)))
    func `Live mode returns liveValue by default`() async throws {

        let api = Dependency.Scope[Fixture.API.self]
        let result = try await api.fetch(id: 1)
        #expect(result == "Live result for 1")
    }

    @Test(.timeLimit(.minutes(1)))
    func `Default init creates live context`() async throws {
        let values = __Dependency.Values()

        let api = values[Fixture.API.self]
        let result = try await api.fetch(id: 1)
        #expect(result == "Live result for 1")
    }

    @Test
    func `withValue resolves liveValue by default`() {
        let values = __Dependency.Values()

        values.withValue(for: Fixture.Unique.Provider.self, mode: .live) { value in
            #expect(value.id == 1)
        }
    }

    @Test
    func `withValue resolves testValue in test mode`() {
        let values = __Dependency.Values()

        values.withValue(for: Fixture.Unique.Provider.self, mode: .test) { value in
            #expect(value.id == 99)
        }
    }

    @Test
    func `withValue resolves previewValue in preview mode`() {
        let values = __Dependency.Values()

        values.withValue(for: Fixture.Unique.Provider.self, mode: .preview) { value in
            #expect(value.id == 50)
        }
    }

    @Test
    func `withValue returns closure result`() {
        let values = __Dependency.Values()

        let doubled = values.withValue(for: Fixture.Unique.Provider.self, mode: .live) { value in
            value.id * 2
        }
        #expect(doubled == 2)
    }

    @Test
    func `set stores noncopyable value`() {
        var values = __Dependency.Values()

        values.set(Fixture.Unique.Provider.self, Fixture.Unique(id: 42))

        values.withValue(for: Fixture.Unique.Provider.self, mode: .live) { value in
            #expect(value.id == 42)
        }
    }

    @Test
    func `set overrides default for all modes`() {
        var values = __Dependency.Values()
        values.set(Fixture.Unique.Provider.self, Fixture.Unique(id: 42))

        values.withValue(for: Fixture.Unique.Provider.self, mode: .live) { value in
            #expect(value.id == 42)
        }
        values.withValue(for: Fixture.Unique.Provider.self, mode: .test) { value in
            #expect(value.id == 42)
        }
        values.withValue(for: Fixture.Unique.Provider.self, mode: .preview) { value in
            #expect(value.id == 42)
        }
    }

    @Test(.timeLimit(.minutes(1)))
    func `Copyable subscript get still works`() async throws {
        let values = __Dependency.Values()
        let api = values[Fixture.API.self]
        let result = try await api.fetch(id: 1)
        #expect(result == "Live result for 1")
    }

    @Test(.timeLimit(.minutes(1)))
    func `Copyable subscript set still works`() async throws {
        var values = __Dependency.Values()
        values[Fixture.API.self] = Fixture.API(
            fetch: { id in "Custom \(id)" },
            update: { _, _ in }
        )
        let api = values[Fixture.API.self]
        let result = try await api.fetch(id: 1)
        #expect(result == "Custom 1")
    }

    @Test
    func `Preparation store withValue accesses prepared noncopyable value`() {
        let store = Dependency.Preparation.Store()
        store.set(Fixture.Unique.Provider.self, value: Fixture.Unique(id: 77))

        let result = store.peek(Fixture.Unique.Provider.self) { value in
            value.id
        }
        #expect(result == 77)
    }

    @Test
    func `Preparation store withValue returns nil when not prepared`() {
        let store = Dependency.Preparation.Store()

        let result: Int? = store.peek(Fixture.Unique.Provider.self) { value in
            value.id
        }
        #expect(result == nil)
    }

    @Test
    func `Copyable Preparation Store get still works`() {
        let store = Dependency.Preparation.Store()
        store.set(
            Fixture.API.self,
            value: Fixture.API(
                fetch: { _ in "Prepared" },
                update: { _, _ in }
            )
        )
        let api = store.get(Fixture.API.self)
        #expect(api != nil)
    }

    @Test
    func `Copyable Preparation Store remove still works`() {
        let store = Dependency.Preparation.Store()
        store.set(
            Fixture.API.self,
            value: Fixture.API(
                fetch: { _ in "Prepared" },
                update: { _, _ in }
            )
        )
        let removed = store.remove(Fixture.API.self)
        #expect(removed != nil)
        #expect(store.get(Fixture.API.self) == nil)
    }
}

extension __Dependency.Values.Test.`Edge Case` {
    @Test(.timeLimit(.minutes(1)))
    func `Overwriting a value replaces it`() async throws {
        var values = __Dependency.Values()

        values[Fixture.API.self] = Fixture.API(
            fetch: { _ in "First" },
            update: { _, _ in }
        )

        values[Fixture.API.self] = Fixture.API(
            fetch: { _ in "Second" },
            update: { _, _ in }
        )

        let api = values[Fixture.API.self]
        let result = try await api.fetch(id: 1)
        #expect(result == "Second")
    }

    @Test(.timeLimit(.minutes(1)))
    func `Multiple different keys are independent`() async throws {
        var values = __Dependency.Values()

        values[Fixture.API.self] = Fixture.API(
            fetch: { _ in "Custom Fixture.API" },
            update: { _, _ in }
        )

        let testApi = values[Fixture.API.self]
        let testResult = try await testApi.fetch(id: 1)
        #expect(testResult == "Custom Fixture.API")
    }

    @Test
    func `set replaces previously stored noncopyable value`() {
        var values = __Dependency.Values()

        values.set(Fixture.Unique.Provider.self, Fixture.Unique(id: 1))
        values.set(Fixture.Unique.Provider.self, Fixture.Unique(id: 2))

        values.withValue(for: Fixture.Unique.Provider.self, mode: .live) { value in
            #expect(value.id == 2)
        }
    }

    @Test
    func `A stored value lives until it is replaced or its last container goes`() {
        weak var first: Fixture.Object?
        weak var second: Fixture.Object?
        do {
            var values = __Dependency.Values()
            do {
                let object = Fixture.Object()
                first = object
                values[Fixture.Object.Provider.self] = object
            }
            let copy = values
            do {
                let object = Fixture.Object()
                second = object
                values[Fixture.Object.Provider.self] = object
            }
            withExtendedLifetime(copy) {
                #expect(first != nil)
            }
            withExtendedLifetime(values) {
                #expect(second != nil)
            }
        }
        #expect(first == nil)
        #expect(second == nil)
    }

    @Test
    func `Multiple noncopyable keys are independent`() {
        var values = __Dependency.Values()

        values.set(Fixture.Unique.Provider.self, Fixture.Unique(id: 42))
        values.set(Fixture.Unique.Token.self, Fixture.Unique(id: 84))

        values.withValue(for: Fixture.Unique.Provider.self, mode: .live) { value in
            #expect(value.id == 42)
        }
        values.withValue(for: Fixture.Unique.Token.self, mode: .live) { value in
            #expect(value.id == 84)
        }
    }

    @Test
    func `Noncopyable withValue falls through to prepared store`() {
        let store = Dependency.Preparation.Store()
        store.set(Fixture.Unique.Provider.self, value: Fixture.Unique(id: 77))

        var values = __Dependency.Values(preparedStore: store)

        values.withValue(for: Fixture.Unique.Provider.self, mode: .live) { value in
            #expect(value.id == 77)
        }

        values.set(Fixture.Unique.Provider.self, Fixture.Unique(id: 42))
        values.withValue(for: Fixture.Unique.Provider.self, mode: .live) { value in
            #expect(value.id == 42)
        }
    }

    @Test
    func `withValue works with Copyable values too`() {
        let values = __Dependency.Values()

        let result = values.withValue(for: Fixture.API.self, mode: .live) { _ in
            true
        }
        #expect(result == true)
    }

    @Test
    func `Merging preserves noncopyable values from both containers`() {
        var a = __Dependency.Values()
        a.set(Fixture.Unique.Provider.self, Fixture.Unique(id: 10))

        var b = __Dependency.Values()
        b.set(Fixture.Unique.Token.self, Fixture.Unique(id: 20))

        let merged = a.merging(b)

        merged.withValue(for: Fixture.Unique.Provider.self, mode: .live) { value in
            #expect(value.id == 10)
        }
        merged.withValue(for: Fixture.Unique.Token.self, mode: .live) { value in
            #expect(value.id == 20)
        }
    }

    @Test
    func `Merging with overlap uses latter container`() {
        var a = __Dependency.Values()
        a.set(Fixture.Unique.Provider.self, Fixture.Unique(id: 10))

        var b = __Dependency.Values()
        b.set(Fixture.Unique.Provider.self, Fixture.Unique(id: 20))

        let merged = a.merging(b)

        merged.withValue(for: Fixture.Unique.Provider.self, mode: .live) { value in
            #expect(value.id == 20)
        }
    }
}

extension __Dependency.Values.Test.Performance {
    @Test(.timeLimit(.minutes(1)))
    func `Subscript access`() async throws {
        let values = __Dependency.Values()

        for _ in 0..<100 {
            _ = values[Fixture.API.self]
        }

        for _ in 0..<1000 {
            _ = values[Fixture.API.self]
        }
    }

    @Test
    func `Subscript write`() {
        var values = __Dependency.Values()
        let api = Fixture.API(
            fetch: { _ in "Test" },
            update: { _, _ in }
        )

        for _ in 0..<100 {
            values[Fixture.API.self] = api
        }

        for _ in 0..<1000 {
            values[Fixture.API.self] = api
        }
    }

    @Test
    func `withValue access`() {
        let values = __Dependency.Values()

        for _ in 0..<100 {
            values.withValue(for: Fixture.Unique.Provider.self, mode: .live) { _ in }
        }

        for _ in 0..<1000 {
            values.withValue(for: Fixture.Unique.Provider.self, mode: .live) { _ in }
        }
    }

    @Test
    func `set noncopyable value`() {
        var values = __Dependency.Values()

        for _ in 0..<100 {
            values.set(Fixture.Unique.Provider.self, Fixture.Unique(id: 1))
        }

        for _ in 0..<1000 {
            values.set(Fixture.Unique.Provider.self, Fixture.Unique(id: 1))
        }
    }
}
