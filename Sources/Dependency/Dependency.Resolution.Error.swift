extension __Dependency.Resolution {

    @frozen public enum Error: Swift.Error, Sendable, Equatable {

        case cycle(trace: Trace)
    }
}
