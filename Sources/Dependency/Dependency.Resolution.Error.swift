extension __Dependency.Resolution {

    public enum Error: Swift.Error, Sendable, Equatable {

        case cycle(trace: Trace)
    }
}
