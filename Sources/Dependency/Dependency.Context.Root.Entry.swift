extension __DependencyContext.Root {

    internal enum Entry: Sendable {

        case evaluating(Pending)

        case kept(__Dependency.Kept)
    }
}
