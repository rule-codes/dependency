import Dependency
import Testing

extension `Dependency Tests` {
    @Suite
    struct `The program stops where a dependency has no value to give` {

        enum Circular: Dependency.Key {
            static var liveValue: Int { Dependency<Never>.Context.current[Circular.self] + 1 }
        }

        enum Strict: Dependency.Key.Strict {
            static var liveValue: Int { 1 }
        }

        #if os(macOS) || os(Linux) || os(Windows)
            @Test(.timeLimit(.minutes(1)))
            func `A strict key read in test mode without an override stops the program`() async {
                await #expect(processExitsWith: .failure) {
                    withDependencies(mode: .test) { _ in
                    } operation: {
                        _ = Dependency<Never>.Context.current[Strict.self]
                    }
                }
            }

            @Test(.timeLimit(.minutes(1)))
            func `A default that reads its own key stops the program`() async {
                await #expect(processExitsWith: .failure) {
                    _ = Dependency<Never>.Context.current[Circular.self]
                }
            }

            #if DEBUG
                @Test(.timeLimit(.minutes(1)))
                func `A test only key read in live mode without an override stops a debug build`() async {
                    await #expect(processExitsWith: .failure) {
                        _ = Dependency<Never>.Context.current[Trial.self]
                    }
                }
            #else
                @Test(.timeLimit(.minutes(1)))
                func `A test only key read in live mode without an override is named once in a release build`() async {
                    let result = await #expect(processExitsWith: .success, observing: [\.standardOutputContent]) {
                        _ = Dependency<Never>.Context.current[Trial.self]
                        _ = Dependency<Never>.Context.current[Trial.self]
                        _ = Dependency<Never>.Context.current[Trial.self]
                    }
                    let output = String(decoding: result?.standardOutputContent ?? [], as: UTF8.self)

                    #expect(output.split(separator: "Test default served in live mode: key 'Trial'").count == 2)
                }
            #endif
        #endif
    }
}
