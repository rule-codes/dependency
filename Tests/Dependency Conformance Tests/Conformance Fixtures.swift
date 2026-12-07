import Dependency
import Synchronization

enum Greeting: Dependency.Key {
    static var liveValue: String { "live greeting" }
    static var testValue: String { "test greeting" }
    static var previewValue: String { "preview greeting" }
}

extension Dependency.Values {
    var greeting: String {
        get { self[Greeting.self] }
        set { self[Greeting.self] = newValue }
    }
}

private enum LiveOnlyKey: Dependency.Key {
    typealias Value = String
    static var liveValue: String { "only live" }
}

extension Dependency.Values {
    var liveOnly: String {
        get { self[LiveOnlyKey.self] }
        set { self[LiveOnlyKey.self] = newValue }
    }
}

private enum LiveAndPreviewKey: Dependency.Key {
    static var liveValue: String { "live half" }
    static var previewValue: String { "preview half" }
}

extension Dependency.Values {
    var liveAndPreview: String {
        get { self[LiveAndPreviewKey.self] }
        set { self[LiveAndPreviewKey.self] = newValue }
    }
}

enum Probe: Dependency.Key.Test {
    static var testValue: String { "only test" }
}

extension Dependency.Values {
    var testOnly: String {
        get { self[Probe.self] }
        set { self[Probe.self] = newValue }
    }
}

private enum NumberKey: Dependency.Key {
    typealias Value = Int
    static var liveValue: Int { 0 }
}

extension Dependency.Values {
    var number: Int {
        get { self[NumberKey.self] }
        set { self[NumberKey.self] = newValue }
    }
}

enum Failure: Swift.Error, Equatable {
    case expected
}

final class Recorder<Element: Sendable>: Sendable {
    private let storage = Mutex<[Element]>([])

    func append(_ element: Element) {
        storage.withLock { $0.append(element) }
    }

    var elements: [Element] {
        storage.withLock { $0 }
    }
}

/// An actor of its own. A test that awaits `visit()` crosses a real suspension point onto another executor, where the
/// dependencies in scope must survive.
actor Elsewhere {
    func visit() {}
}
