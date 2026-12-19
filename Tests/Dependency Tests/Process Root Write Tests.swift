import Dependency_Test_Support
import Synchronization
import Testing

@testable import Dependency

#if DEBUG
    @Suite
    struct `Process Root Write Tests` {

        @Test
        func `A test without the trait that writes to the process root is warned`() {
            let messages = Mutex<[String]>([])
            __Dependency.Diagnostics.$sink.withValue({ message in messages.withLock { $0.append(message) } }) {
                __Dependency.Diagnostics.writingRoot(.process)
            }
            let warned = messages.withLock { $0 }
            #expect(warned.count == 1)
            #expect(warned.first?.contains("dependency") == true)
        }

        @Test(.dependency(\.simple, "trait"))
        func `A test with the trait that writes dependencies is not warned`() {
            let messages = Mutex<[String]>([])
            __Dependency.Diagnostics.$sink.withValue({ message in messages.withLock { $0.append(message) } }) {
                prepareDependencies { $0.simple = "prepared" }
            }
            #expect(messages.withLock { $0 }.isEmpty)
        }

        @Test
        func `A write outside a test is not warned`() async {
            let messages = Mutex<[String]>([])
            await Task.detached {
                __Dependency.Diagnostics.$sink.withValue({ message in messages.withLock { $0.append(message) } }) {
                    __Dependency.Diagnostics.writingRoot(.process)
                }
            }.value
            #expect(messages.withLock { $0 }.isEmpty)
        }
    }
#endif
