internal import Synchronization

extension __DependencyContext.Root {

    internal final class Pending: Sendable {

        internal let lock: Mutex<Void>

        internal init() {
            self.lock = Mutex(())
        }
    }
}
