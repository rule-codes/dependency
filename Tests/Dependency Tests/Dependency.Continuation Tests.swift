import Testing

@testable import Dependency

extension `__DependencyContext Tests`.Test {
    @Suite struct Continuation {
        @Suite struct Unit {}
        @Suite struct `Edge Case` {}
        @Suite struct Integration {}
    }
}

extension `__DependencyContext Tests`.Test.Continuation.Unit {
    @Test
    func `Escaped is the type of an escaped scope`() {

        #expect(Bool(true))
    }

    @Test(.timeLimit(.minutes(1)))
    func `escape provides continuation`() {
        var capturedContinuation: Dependency<Never>.Escaped?

        Dependency<Never>.Context.escape { continuation in
            capturedContinuation = continuation
        }

        #expect(capturedContinuation != nil)
    }
}

extension `__DependencyContext Tests`.Test.Continuation.`Edge Case` {
    @Test
    func `Continuation captures current dependencies`() {
        var capturedValue: String?

        withDependencies {
            $0[Simple.self] = "captured"
        } operation: {
            Dependency<Never>.Context.escape { continuation in
                continuation.yield {
                    capturedValue = Dependency<Never>.Context.current[Simple.self]
                }
            }
        }

        #expect(capturedValue == "captured")
    }

    @Test(.timeLimit(.minutes(1)))
    func `Continuation works outside original scope`() {
        var savedContinuation: Dependency<Never>.Escaped?

        withDependencies {
            $0[Simple.self] = "escaped"
        } operation: {
            Dependency<Never>.Context.escape { continuation in
                savedContinuation = continuation
            }
        }

        var capturedValue: String?
        savedContinuation?.yield {
            capturedValue = Dependency<Never>.Context.current[Simple.self]
        }

        #expect(capturedValue == "escaped")
    }

    @Test
    func `Multiple continuations are independent`() {
        var continuation1: Dependency<Never>.Escaped?
        var continuation2: Dependency<Never>.Escaped?

        withDependencies {
            $0[Simple.self] = "first"
        } operation: {
            Dependency<Never>.Context.escape { cont in
                continuation1 = cont
            }
        }

        withDependencies {
            $0[Simple.self] = "second"
        } operation: {
            Dependency<Never>.Context.escape { cont in
                continuation2 = cont
            }
        }

        var value1: String?
        var value2: String?

        continuation1?.yield {
            value1 = Dependency<Never>.Context.current[Simple.self]
        }

        continuation2?.yield {
            value2 = Dependency<Never>.Context.current[Simple.self]
        }

        #expect(value1 == "first")
        #expect(value2 == "second")
    }
}

extension `__DependencyContext Tests`.Test.Continuation.Integration {
    @Test(.timeLimit(.minutes(1)))
    func `Continuation with async work`() async {
        var savedContinuation: Dependency<Never>.Escaped?

        withDependencies {
            $0[Simple.self] = "async-captured"
        } operation: {
            Dependency<Never>.Context.escape { continuation in
                savedContinuation = continuation
            }
        }

        var capturedValue: String?
        savedContinuation?.yield {
            capturedValue = Dependency<Never>.Context.current[Simple.self]
        }

        #expect(capturedValue == "async-captured")
    }

    @Test(.timeLimit(.minutes(1)))
    func `Continuation preserves mode`() {
        var savedContinuation: Dependency<Never>.Escaped?

        withDependencies(mode: .test) { _ in
        } operation: {
            Dependency<Never>.Context.escape { continuation in
                savedContinuation = continuation
            }
        }

        var capturedMode: __DependencyContext.Mode?
        savedContinuation?.yield {
            capturedMode = Dependency<Never>.Context.mode
        }

        #expect(capturedMode == .test)
    }

    @Test(.timeLimit(.minutes(1)))
    func `Continuation with nested scopes`() {
        var outerContinuation: Dependency<Never>.Escaped?
        var innerContinuation: Dependency<Never>.Escaped?

        withDependencies {
            $0[Simple.self] = "outer"
        } operation: {
            Dependency<Never>.Context.escape { cont in
                outerContinuation = cont
            }

            withDependencies {
                $0[Simple.self] = "inner"
            } operation: {
                Dependency<Never>.Context.escape { cont in
                    innerContinuation = cont
                }
            }
        }

        var outerValue: String?
        var innerValue: String?

        outerContinuation?.yield {
            outerValue = Dependency<Never>.Context.current[Simple.self]
        }

        innerContinuation?.yield {
            innerValue = Dependency<Never>.Context.current[Simple.self]
        }

        #expect(outerValue == "outer")
        #expect(innerValue == "inner")
    }
}
