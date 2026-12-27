internal import _Concurrency

extension __DependencyContext.Root {

    internal struct Evaluation: Sendable {

        internal let pending: Pending

        internal let task: Int?

        internal init(_ pending: Pending) {
            self.pending = pending
            self.task = Self.running
        }
    }
}

extension __DependencyContext.Root.Evaluation {

    private static var running: Int? {
        unsafe withUnsafeCurrentTask { task in unsafe task?.hashValue }
    }

    internal func isRunning(_ pending: __DependencyContext.Root.Pending) -> Bool {
        self.pending === pending && task == Self.running
    }
}
