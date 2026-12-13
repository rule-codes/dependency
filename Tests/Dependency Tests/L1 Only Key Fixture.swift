import Dependency

enum Lower: Dependency.Key {
    static var liveValue: String { "l1-live" }
    static var testValue: String { "l1-test" }
}

enum Trial: Dependency.Key.Test {
    static var testValue: Int { 7 }
}
