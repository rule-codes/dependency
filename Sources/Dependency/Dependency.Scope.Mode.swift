extension __Dependency.Scope {

    @frozen public enum Mode: Sendable, Hashable {

        case live

        case preview

        case test
    }
}
