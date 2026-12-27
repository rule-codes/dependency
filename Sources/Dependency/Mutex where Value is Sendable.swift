internal import Synchronization

extension Mutex where Value: Sendable {

    internal func replace<Dropped: Sendable>(_ change: (inout Value) -> Dropped) {
        let dropped = withLock { value in change(&value) }
        // SAFETY: a release build may let go of an unused result while the lock is held, and its deinit may take the lock again.
        withExtendedLifetime(dropped) {}
    }
}
