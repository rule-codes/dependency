internal import Synchronization

extension __DependencyContext.Root {

    internal final class Pending: Sendable {

        // swift-linter:disable:next lock without reason
        // REASON: a latch for one default: the first thread holds it while it makes the value and leaves the value in it; a thread that reads the key meanwhile is synchronous, so it blocks on the latch and reads the value there.
        internal let made: Mutex<(any Sendable)?>

        internal init() {
            self.made = Mutex(nil)
        }
    }
}
