extension __DependencyContext.Root {

    internal struct Slot: Hashable, Sendable {

        internal let key: ObjectIdentifier

        internal let mode: __Dependency.Scope.Mode
    }
}
