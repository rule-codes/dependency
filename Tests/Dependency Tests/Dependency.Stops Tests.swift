import Dependency
import Testing

#if canImport(Foundation)
    import Foundation
    import Dependency_Foundation_Integration
#endif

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
            #endif
        #endif

        #if canImport(Foundation)
            @Test(arguments: [
                __DependencyContext.Mode.live, .preview, .test,
            ])
            func `The calendar is the autoupdating calendar in every mode`(
                mode: __DependencyContext.Mode
            ) {
                withDependencies(mode: mode) { _ in
                } operation: {
                    let calendar = Dependency<Never>.Context.current.calendar
                    #expect(calendar == Calendar.autoupdatingCurrent)
                }
            }
        #endif
    }
}
