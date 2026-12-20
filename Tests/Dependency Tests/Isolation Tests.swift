import Dependency_Test_Support
import Testing

@testable import Dependency

enum `Isolation Tests` {}

extension `Isolation Tests` {
    @Suite
    struct `Isolation` {
    }
}

extension `Isolation Tests`.`Isolation` {
    @Suite struct Test {
        @Suite struct Unit {}
        @Suite struct `Edge Case` {}
        @Suite struct Integration {}
    }
}

extension `Isolation Tests`.`Isolation`.Test.Unit {
    @Test(.dependencies)
    func `Each test starts with clean context`() {
        @Dependency(\.counting) var counting

        let value = counting.increment()
        #expect(value == 1)
    }

    @Test(.dependencies)
    func `Each test starts with clean context (duplicate)`() {
        @Dependency(\.counting) var counting

        let value = counting.increment()
        #expect(value == 1)
    }

    @Test
    func `withDependencies creates isolated scope`() {
        @Dependency(\.simple) var simple

        let outside = simple

        withDependencies {
            $0.simple = "inside-scope"
        } operation: {
            let inside = Dependency<Never>.Context.current.simple
            #expect(inside == "inside-scope")
        }

        #expect(simple == outside)
    }
}

extension `Isolation Tests`.`Isolation`.Test.`Edge Case` {
    @Test(.timeLimit(.minutes(1)))
    func `Concurrent scopes are isolated`() async {
        let iterations = 10

        await withTaskGroup(of: Void.self) { group in
            for i in (0..<iterations) {
                group.addTask {
                    await withDependencies {
                        $0.simple = "task-\(i)"
                    } operation: {
                        await Elsewhere().visit()

                        let value = Dependency<Never>.Context.current.simple
                        #expect(value == "task-\(i)")
                    }
                }
            }

            await group.waitForAll()
        }
    }

    @Test
    func `Nested scopes maintain correct hierarchy`() {
        withDependencies {
            $0.simple = "level-1"
            $0.eagerChild = 1
        } operation: {
            #expect(Dependency<Never>.Context.current.simple == "level-1")
            #expect(Dependency<Never>.Context.current.eagerChild == 1)

            withDependencies {
                $0.simple = "level-2"
            } operation: {
                #expect(Dependency<Never>.Context.current.simple == "level-2")
                #expect(Dependency<Never>.Context.current.eagerChild == 1)

                withDependencies {
                    $0.eagerChild = 3
                } operation: {
                    #expect(Dependency<Never>.Context.current.simple == "level-2")
                    #expect(Dependency<Never>.Context.current.eagerChild == 3)
                }
            }
        }
    }

    @Test
    func `Mode isolation across scopes`() {
        withDependencies(mode: .test) { _ in
        } operation: {
            #expect(Dependency<Never>.Context.mode == .test)

            withDependencies(mode: .preview) { _ in
            } operation: {
                #expect(Dependency<Never>.Context.mode == .preview)
            }

            #expect(Dependency<Never>.Context.mode == .test)
        }
    }

    @Test
    func `Continuation preserves isolation`() {
        var captured1: String?
        var captured2: String?

        var continuation1: Dependency<Never>.Escaped?
        var continuation2: Dependency<Never>.Escaped?

        withDependencies {
            $0.simple = "context-1"
        } operation: {
            Dependency<Never>.Context.escape { cont in
                continuation1 = cont
            }
        }

        withDependencies {
            $0.simple = "context-2"
        } operation: {
            Dependency<Never>.Context.escape { cont in
                continuation2 = cont
            }
        }

        continuation1?.yield {
            captured1 = Dependency<Never>.Context.current.simple
        }

        continuation2?.yield {
            captured2 = Dependency<Never>.Context.current.simple
        }

        #expect(captured1 == "context-1")
        #expect(captured2 == "context-2")
    }
}

extension `Isolation Tests`.`Isolation`.Test.Integration {
    @Test(.timeLimit(.minutes(1)))
    func `Task isolation with TaskGroup`() async {
        await withDependencies {
            $0.simple = "group-root"
        } operation: {
            let results = await withTaskGroup(of: String.self) { group in
                for i in (0..<3) {
                    group.addTask {
                        await withDependencies {
                            $0.simple = "group-child-\(i)"
                        } operation: {
                            await Elsewhere().visit()
                            return Dependency<Never>.Context.current.simple
                        }
                    }
                }

                var collected: [String] = []
                for await result in group {
                    collected.append(result)
                }
                return collected.sorted()
            }

            #expect(results == ["group-child-0", "group-child-1", "group-child-2"])

            #expect(Dependency<Never>.Context.current.simple == "group-root")
        }
    }

    @Test(.timeLimit(.minutes(1)))
    func `Async sequence isolation`() async {
        await withDependencies {
            $0.simple = "sequence-context"
        } operation: {
            let stream = AsyncStream<String> { continuation in
                continuation.yield(Dependency<Never>.Context.current.simple)
                continuation.yield(Dependency<Never>.Context.current.simple)
                continuation.finish()
            }

            var values: [String] = []
            for await value in stream {
                values.append(value)
            }

            #expect(values == ["sequence-context", "sequence-context"])
        }
    }
}
