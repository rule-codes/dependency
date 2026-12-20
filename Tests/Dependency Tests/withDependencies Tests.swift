import Testing

@testable import Dependency

@Suite
struct `Scope Tests` {
}

extension `Scope Tests` {
    @Suite struct Test {
        @Suite struct Unit {}
        @Suite struct `Edge Case` {}
        @Suite struct Integration {}
    }
}

extension `Scope Tests`.Test.Unit {
    @Test
    func `Basic override works`() throws {
        let result = withDependencies {
            $0[Simple.self] = "overridden"
        } operation: {
            Dependency<Never>.Context.current[Simple.self]
        }

        #expect(result == "overridden")
    }

    @Test
    func `Typed throws preserved`() throws {
        enum TestError: Swift.Error { case expected }

        func throwingOp() throws(TestError) -> String {
            throw TestError.expected
        }

        #expect(throws: TestError.self) {
            try withDependencies {
                $0[Simple.self] = "value"
            } operation: {
                try throwingOp()
            }
        }
    }

    @Test
    func `Mode-aware override works`() throws {
        withDependencies(mode: .test) { _ in

        } operation: {
            #expect(Dependency<Never>.Context.mode == .test)
            let value = Dependency<Never>.Context.current[Simple.self]
            #expect(value == "test")
        }
    }
}

extension `Scope Tests`.Test.`Edge Case` {
    @Test
    func `Nested scopes work correctly`() throws {
        withDependencies {
            $0[Simple.self] = "outer"
        } operation: {
            #expect(Dependency<Never>.Context.current[Simple.self] == "outer")

            withDependencies {
                $0[Simple.self] = "inner"
            } operation: {
                #expect(Dependency<Never>.Context.current[Simple.self] == "inner")
            }

            #expect(Dependency<Never>.Context.current[Simple.self] == "outer")
        }
    }

    @Test
    func `Empty modification preserves existing values`() throws {
        withDependencies {
            $0[Simple.self] = "set"
        } operation: {
            withDependencies { _ in

            } operation: {

                let value = Dependency<Never>.Context.current[Simple.self]
                #expect(value == "set")
            }
        }
    }

    @Test
    func `Return value passes through`() throws {
        let result = withDependencies { _ in
        } operation: {
            42
        }
        #expect(result == 42)
    }
}

extension `Scope Tests`.Test.Integration {
    @Test(.timeLimit(.minutes(1)))
    func `Async variant works`() async throws {
        let result = await withDependencies {
            $0[Simple.self] = "async-value"
        } operation: {
            await Elsewhere().visit()
            return Dependency<Never>.Context.current[Simple.self]
        }

        #expect(result == "async-value")
    }

    @Test(.timeLimit(.minutes(1)))
    func `Async with mode works`() async throws {
        withDependencies(mode: .preview) {
            $0[Simple.self] = "preview-override"
        } operation: {
            #expect(Dependency<Never>.Context.mode == .preview)
            let value = Dependency<Never>.Context.current[Simple.self]
            #expect(value == "preview-override")
        }
    }

    @Test(.timeLimit(.minutes(1)))
    func `Context preserved across await points`() async throws {
        try await withDependencies {
            $0.api = API(
                fetch: { id in "preserved-\(id)" },
                update: { _, _ in }
            )
        } operation: {
            let api = Dependency<Never>.Context.current[API.self]
            let result1 = try await api.fetch(id: 1)
            #expect(result1 == "preserved-1")

            await Elsewhere().visit()

            let result2 = try await api.fetch(id: 2)
            #expect(result2 == "preserved-2")
        }
    }

    @Test
    func `Delegates to Dependency.Scope.with`() throws {
        withDependencies {
            $0[Simple.self] = "delegated"
        } operation: {

            let witnessValue = __Dependency.Scope.current[Simple.self]
            #expect(witnessValue == "delegated")
        }
    }
}
