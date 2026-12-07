extension __Dependency.Scope {

    public enum Mode: Sendable, Equatable {

        case live

        case preview

        case test
    }
}
