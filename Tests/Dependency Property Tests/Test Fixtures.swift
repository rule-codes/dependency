public import Dependency
import Synchronization
import Testing

struct API: Sendable {
    struct Failure: Swift.Error, Sendable {}

    var fetch: @Sendable (_ id: Int) async throws(Failure) -> String
    var update: @Sendable (_ id: Int, _ value: String) async throws(Failure) -> Void
}

extension API {
    func fetch(id: Int) async throws(Failure) -> String {
        try await fetch(id)
    }

    func update(id: Int, value: String) async throws(Failure) {
        try await update(id, value)
    }
}

extension API: Dependency.Key {
    static var liveValue: API {
        API(
            fetch: { id in "Live result for \(id)" },
            update: { _, _ in }
        )
    }

    static var testValue: API {
        API(
            fetch: { id in "Test result for \(id)" },
            update: { _, _ in }
        )
    }
}

extension API {
    /// The value a test trait installs.
    static var custom: API {
        API(
            fetch: { _ in "custom-fetch" },
            update: { _, _ in }
        )
    }
}

extension Dependency.Values {
    var api: API {
        get { self[API.self] }
        set { self[API.self] = newValue }
    }
}

struct Simple: Dependency.Key {}

extension Simple {
    typealias Value = String
    static var liveValue: String { "live" }
    static var testValue: String { "test" }
    static var previewValue: String { "preview" }
}

extension Dependency.Values {
    var simple: String {
        get { self[Simple.self] }
        set { self[Simple.self] = newValue }
    }
}

private enum IntKey: Dependency.Key {}

extension IntKey {
    static var liveValue: Int { -1 }
    static var testValue: Int { 42 }
}

extension Dependency.Values {
    var intValue: Int {
        get { self[IntKey.self] }
        set { self[IntKey.self] = newValue }
    }
}

private enum StringKey: Dependency.Key {}

extension StringKey {
    static var liveValue: String { "live-string" }
    static var testValue: String { "test-string" }
}

extension Dependency.Values {
    var stringValue: String {
        get { self[StringKey.self] }
        set { self[StringKey.self] = newValue }
    }
}

private enum EagerChildKey: Dependency.Key {}

extension EagerChildKey {
    static var liveValue: Int { 1729 }
    static var testValue: Int { 1729 }
}

extension Dependency.Values {
    var eagerChild: Int {
        get { self[EagerChildKey.self] }
        set { self[EagerChildKey.self] = newValue }
    }
}

private enum LazyChildKey: Dependency.Key {}

extension LazyChildKey {
    static var liveValue: @Sendable () -> Int { { 1729 } }
    static var testValue: @Sendable () -> Int { { 1729 } }
}

extension Dependency.Values {
    var lazyChild: @Sendable () -> Int {
        get { self[LazyChildKey.self] }
        set { self[LazyChildKey.self] = newValue }
    }
}

private enum ModeAwareKey: Dependency.Key {}

extension ModeAwareKey {
    static var liveValue: String { "live-default" }
    static var testValue: String { "test-default" }
    static var previewValue: String { "preview-default" }
}

extension Dependency.Values {
    var modeAware: String {
        get { self[ModeAwareKey.self] }
        set { self[ModeAwareKey.self] = newValue }
    }
}

private enum OptionalKey: Dependency.Key {}

extension OptionalKey {
    static var liveValue: String? { "live-optional" }
    static var testValue: String? { nil }
}

extension Dependency.Values {
    var optionalValue: String? {
        get { self[OptionalKey.self] }
        set { self[OptionalKey.self] = newValue }
    }
}

struct Incrementer: Sendable {
    private let _increment: @Sendable () -> Int

    init(_ increment: @escaping @Sendable () -> Int) {
        self._increment = increment
    }
}

extension Incrementer {
    func increment() -> Int {
        _increment()
    }
}

/// A count that each call of a `Incrementer` raises by one.
private final class CallCount: Sendable {
    let raw = Atomic<Int>(0)
}

extension CallCount {
    func increment() -> Int {
        raw.wrappingAdd(1, ordering: .relaxed).newValue
    }
}

private enum CountingKey: Dependency.Key {}

extension CountingKey {
    static var liveValue: Incrementer {
        let count = CallCount()
        return Incrementer { count.increment() }
    }

    static var testValue: Incrementer {
        let count = CallCount()
        return Incrementer { count.increment() }
    }
}

extension Dependency.Values {
    var counting: Incrementer {
        get { self[CountingKey.self] }
        set { self[CountingKey.self] = newValue }
    }
}

/// An actor of its own. A test that awaits `visit()` crosses a real suspension point onto another executor, where the
/// dependencies in scope must survive.
actor Elsewhere {
    func visit() {}
}
