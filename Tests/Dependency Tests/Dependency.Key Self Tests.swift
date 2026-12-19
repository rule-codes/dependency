import Dependency
import Testing

extension `Dependency Tests` {
    @Suite
    struct `A type that is its own key` {
        struct Clock: Dependency.Key, Equatable {
            let name: String

            static var liveValue: Self { Self(name: "live") }
            static var testValue: Self { Self(name: "test") }
        }

        struct Reader {
            @Dependency(Clock.self) var clock
        }

        @Test
        func `is read by its type`() {
            withDependencies(mode: .test) { _ in
            } operation: {
                #expect(Reader().clock == Clock(name: "test"))
                #expect(Dependency<Never>.Context.current[Clock.self] == Clock(name: "test"))
            }
        }

        @Test
        func `is set by its type`() {
            withDependencies {
                $0[Clock.self] = Clock(name: "set")
            } operation: {
                #expect(Reader().clock == Clock(name: "set"))
                #expect(Dependency<Never>.Context.current[Clock.self] == Clock(name: "set"))
            }
        }
    }
}
