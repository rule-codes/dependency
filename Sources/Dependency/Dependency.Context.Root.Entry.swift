extension __DependencyContext.Root {

    internal enum Entry: Sendable {

        case evaluating(Pending)

        case kept(any AnyObject & Sendable)
    }
}
