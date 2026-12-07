import Dependency

enum Lower: Dependency.Key {
    static var liveValue: String { "l1-live" }
    static var testValue: String { "l1-test" }
}
