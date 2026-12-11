extension __Dependency.Resolution {

    @frozen public struct Trace: Sendable, Equatable {

        public let stack: [ObjectIdentifier]

        public let mode: __Dependency.Scope.Mode

        @inlinable
        public init(stack: [ObjectIdentifier], mode: __Dependency.Scope.Mode) {
            self.stack = stack
            self.mode = mode
        }
    }
}
