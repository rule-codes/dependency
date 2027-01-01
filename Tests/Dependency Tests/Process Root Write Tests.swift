import Dependency_Test_Support
import Standard_Library_Extensions_Test_Support
import Synchronization
import Testing

@testable import Dependency

#if DEBUG
    extension `Dependency Tests` {
        @Suite(.hang)
        struct `Process Root` {

            private static func messages(during body: () -> Void) -> [String] {
                // SAFETY: a Mutex, not an actor: it guards only short appends and reads of this record, none across an await; no atomic holds a collection.
                let messages = Mutex<[String]>([])
                `Process Root Write`.$sink.withValue(
                    { message in messages.withLock { $0.append(message) } },
                    operation: body
                )
                return messages.withLock { $0 }
            }

            #if canImport(Glibc) || canImport(Darwin)
                @Test
                func `A test without the trait that writes to the process root is warned`() {
                    let warned = Self.messages { prepareDependencies { _ in } }
                    #expect(warned.count == 1)
                    #expect(warned.first?.contains("dependency trait") == true)
                }
            #endif

            @Test(.dependency(\.simple, "trait"))
            func `A test with the trait that writes dependencies is not warned`() {
                #expect(Self.messages { prepareDependencies { _ in } }.isEmpty)
            }

            @Test
            func `A write outside a test is not warned`() async {
                // SAFETY: a Mutex, not an actor: it guards only short appends and reads of this record, none across an await; no atomic holds a collection.
                let messages = Mutex<[String]>([])
                await Task.detached {
                    `Process Root Write`.$sink.withValue(
                        { message in messages.withLock { $0.append(message) } },
                        operation: { `Process Root Write`.notice() }
                    )
                }.value
                #expect(messages.withLock { $0 }.isEmpty)
            }
        }
    }
#endif
