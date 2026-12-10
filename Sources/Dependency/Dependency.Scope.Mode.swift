extension __Dependency.Scope {

    public enum Mode: Sendable, Hashable {

        case live

        case preview

        case test
    }
}
