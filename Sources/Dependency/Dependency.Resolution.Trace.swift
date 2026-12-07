extension Dependency.Resolution {

    public struct Trace: Sendable, Equatable {

        public let stack: [ObjectIdentifier]

        public let mode: Dependency.Scope.Mode

        @inlinable
        public init(stack: [ObjectIdentifier], mode: Dependency.Scope.Mode) {
            self.stack = stack
            self.mode = mode
        }
    }
}
