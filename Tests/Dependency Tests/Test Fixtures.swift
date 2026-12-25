import Dependency

enum Fixture {}

extension Fixture {
    struct Failure: Swift.Error, Sendable {}
}

extension Fixture {
    struct API: Sendable {
        var fetch: @Sendable (_ id: Int) async throws(Fixture.Failure) -> String
        var update: @Sendable (_ id: Int, _ value: String) async throws(Fixture.Failure) -> Void
    }
}

extension Fixture.API {
    func fetch(id: Int) async throws(Fixture.Failure) -> String {
        try await fetch(id)
    }

    func update(id: Int, value: String) async throws(Fixture.Failure) {
        try await update(id, value)
    }

}

extension Fixture {
    struct Unique: ~Copyable, Sendable {
        let id: Int
    }
}

extension Fixture.Unique {
    struct Provider: Dependency.Key, Sendable {
    }
}

extension Fixture.Unique.Provider {
    typealias Value = Fixture.Unique

    static var liveValue: Fixture.Unique { Fixture.Unique(id: 1) }
    static var testValue: Fixture.Unique { Fixture.Unique(id: 99) }
    static var previewValue: Fixture.Unique { Fixture.Unique(id: 50) }
}

extension Fixture.Unique {
    struct Token: Dependency.Key, Sendable {
    }
}

extension Fixture.Unique.Token {
    typealias Value = Fixture.Unique

    static var liveValue: Fixture.Unique { Fixture.Unique(id: 1000) }
    static var testValue: Fixture.Unique { Fixture.Unique(id: 9999) }
    static var previewValue: Fixture.Unique { Fixture.Unique(id: 5000) }
}

extension Fixture {
    final class Object: Sendable {}
}

extension Fixture.Object {
    enum Provider: Dependency.Key {}
}

extension Fixture.Object.Provider {
    static var liveValue: Fixture.Object? { nil }
}

extension Fixture {
    struct Scoped: ~Copyable, ~Escapable, Sendable {
        let id: Int
    }
}

extension Fixture.Scoped {
    struct Provider: Dependency.Key, Sendable {
    }
}

extension Fixture.Scoped.Provider {
    typealias Value = Fixture.Scoped

    static var liveValue: Fixture.Scoped { fatalError("A nonescapable value requires a scope") }
    static var testValue: Fixture.Scoped { fatalError("A nonescapable value requires a scope") }
    static var previewValue: Fixture.Scoped { fatalError("A nonescapable value requires a scope") }
}

extension Fixture.API: Dependency.Key {
    static var liveValue: Fixture.API {
        Fixture.API(
            fetch: { id in "Live result for \(id)" },
            update: { _, _ in }
        )
    }

    static var testValue: Fixture.API {
        Fixture.API(
            fetch: { id in "Test result for \(id)" },
            update: { _, _ in }
        )
    }
}
