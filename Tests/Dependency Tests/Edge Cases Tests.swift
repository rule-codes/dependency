import Testing

@testable import Dependency

enum `Edge Cases Tests` {}

extension `Edge Cases Tests` {
    @Suite
    struct `Edge Cases` {
    }
}

extension `Edge Cases Tests`.`Edge Cases` {
    @Suite struct Test {
        @Suite struct Unit {}
        @Suite struct `Edge Case` {}
        @Suite struct Integration {}
    }
}

extension `Edge Cases Tests`.`Edge Cases`.Test.Unit {
    @Test
    func `Dependency with type-based subscript access`() {
        struct MyDependency: Dependency.Key {
            typealias Value = Int
            static var liveValue: Int { -1 }
            static var testValue: Int { 42 }
        }

        withDependencies {
            $0[MyDependency.self] = 100
        } operation: {
            #expect(Dependency<Never>.Context.current[MyDependency.self] == 100)
        }
    }

    @Test
    func `Dependency with struct key and value`() {
        struct Config: Sendable, Equatable {
            let name: String
            let version: Int
        }

        struct ConfigKey: Dependency.Key {
            typealias Value = Config
            static var liveValue: Config { Config(name: "live", version: 1) }
            static var testValue: Config { Config(name: "test", version: 0) }
        }

        withDependencies {
            $0[ConfigKey.self] = Config(name: "custom", version: 99)
        } operation: {
            let config = Dependency<Never>.Context.current[ConfigKey.self]
            #expect(config.name == "custom")
            #expect(config.version == 99)
        }
    }

    @Test
    func `Dependency with closure value`() {
        struct ActionKey: Dependency.Key {
            typealias Value = @Sendable () -> Int
            static var liveValue: @Sendable () -> Int { { -1 } }
            static var testValue: @Sendable () -> Int { { 42 } }
        }

        withDependencies {
            $0[ActionKey.self] = { 100 }
        } operation: {
            let action = Dependency<Never>.Context.current[ActionKey.self]
            #expect(action() == 100)
        }
    }
}

extension `Edge Cases Tests`.`Edge Cases`.Test.`Edge Case` {
    @Test
    func `Deeply nested model hierarchy`() {
        final class NestedModel: Sendable {
            func getIntValue() -> Int {
                Dependency<Never>.Context.current.intValue
            }
            func getStringValue() -> String {
                Dependency<Never>.Context.current.stringValue
            }
            init() {}
        }

        let model1 = withDependencies {
            $0.intValue = 1
            $0.stringValue = "first"
        } operation: {
            NestedModel()
        }

        let model2 = withDependencies {
            $0.intValue = 2
            $0.stringValue = "second"
        } operation: {
            NestedModel()
        }

        withDependencies {
            $0.intValue = 100
            $0.stringValue = "hundred"
        } operation: {
            #expect(model1.getIntValue() == 100)
            #expect(model1.getStringValue() == "hundred")
            #expect(model2.getIntValue() == 100)
            #expect(model2.getStringValue() == "hundred")
        }

        #expect(model1.getIntValue() == -1)
        #expect(model1.getStringValue() == "live-string")
    }

    @Test
    func `Multiple dependencies in single access`() {
        struct MultiAccessor: Sendable {
            func allValues() -> (Int, Int, String) {
                let context = Dependency<Never>.Context.current
                return (context.intValue, context.intValue, context.stringValue)
            }
        }

        let accessor = MultiAccessor()

        withDependencies {
            $0.intValue = 99
            $0.stringValue = "multi"
        } operation: {
            let values = accessor.allValues()
            #expect(values.0 == 99)
            #expect(values.1 == 99)
            #expect(values.2 == "multi")
        }
    }

    @Test
    func `Empty withDependencies scope`() {
        withDependencies(mode: .test) { _ in

        } operation: {
            @Dependency(\.intValue) var value
            #expect(value == 42)
        }
    }

    @Test
    func `Throws preservation in sync context`() throws {
        struct TestError: Swift.Error, Equatable {}

        #expect(throws: TestError.self) {
            try withDependencies {
                $0.intValue = 99
            } operation: {
                throw TestError()
            }
        }
    }

    @Test(.timeLimit(.minutes(1)))
    func `Throws preservation in async context`() async throws {
        struct AsyncError: Swift.Error, Equatable {}

        await #expect(throws: AsyncError.self) {
            try await withDependencies {
                $0.intValue = 99
            } operation: {
                await Elsewhere().visit()
                throw AsyncError()
            }
        }
    }
}

extension `Edge Cases Tests`.`Edge Cases`.Test.Integration {
    @Test(.timeLimit(.minutes(1)))
    func `Actor with dependencies`() async {
        actor DependentActor {
            func getValue() -> Int {
                Dependency<Never>.Context.current.intValue
            }
        }

        let actor = DependentActor()

        await withDependencies {
            $0.intValue = 999
        } operation: {
            let value = await actor.getValue()
            #expect(value == 999)
        }
    }

    @Test(.timeLimit(.minutes(1)))
    func `Global actor isolated dependencies`() async {
        @MainActor
        struct MainActorType {
            func getValue() -> Int {
                Dependency<Never>.Context.current.intValue
            }
        }

        await withDependencies {
            $0.intValue = 888
        } operation: {
            let type = MainActorType()
            let value = await type.getValue()
            #expect(value == 888)
        }
    }

    @Test
    func `Dependency in computed property`() {
        struct ComputedType: Sendable {
            var base: Int {
                Dependency<Never>.Context.current.intValue
            }

            var doubled: Int {
                base * 2
            }

            var quadrupled: Int {
                doubled * 2
            }
        }

        let computed = ComputedType()

        withDependencies {
            $0.intValue = 10
        } operation: {
            #expect(computed.doubled == 20)
            #expect(computed.quadrupled == 40)
        }
    }

    @Test(.timeLimit(.minutes(1)))
    func `Concurrent access to same dependency`() async {
        let iterations = 100

        await withDependencies {
            $0.intValue = 42
        } operation: {
            let results = await withTaskGroup(of: Int.self) { group in
                for _ in 0..<iterations {
                    group.addTask {
                        Dependency<Never>.Context.current.intValue
                    }
                }

                var collected: [Int] = []
                for await result in group {
                    collected.append(result)
                }
                return collected
            }

            #expect(results.count == iterations)
            #expect(results.allSatisfy { $0 == 42 })
        }
    }
}
