import Dependency
import Testing

enum `Dependency Tests` {}

extension `Dependency Tests` {
    @Suite
    struct `Keys distinguish dependencies` {
        enum First: Dependency.Key {}

        enum Second: Dependency.Key {}

        enum Default: Dependency.Key {}

        enum Third: Dependency.Key {}

        static func read<K: Dependency.Key>(
            _ key: K.Type,
            from values: Dependency.Values
        ) -> K.Value
        where K.Value: Copyable & Escapable {
            values[key]
        }

    }
}

extension `Dependency Tests`.`Keys distinguish dependencies`.First {
    static var liveValue: Int { 1 }
    static var testValue: Int { 101 }
}

extension `Dependency Tests`.`Keys distinguish dependencies`.Second {
    static var liveValue: Int { 1 }
    static var testValue: Int { 102 }
}

extension `Dependency Tests`.`Keys distinguish dependencies`.Default {
    static var liveValue: String { "default" }
}

extension `Dependency Tests`.`Keys distinguish dependencies`.Third {
    static var liveValue: String { "third" }
}

extension `Dependency Tests`.`Keys distinguish dependencies` {
    @Test
    func `Distinct keys with the same value type retain independent overrides`() {
        var values = __Dependency.Values()
        #expect(values[Self.First.self] == values[Self.Second.self])

        values[Self.First.self] = 42
        #expect(values[Self.Second.self] == 1)
        values[Self.Second.self] = 43
        #expect(values[Self.First.self] == 42)
        #expect(values[Self.Second.self] == 43)
    }

    @Test
    func `Each key selects its own test default`() {
        let values = __Dependency.Values.test

        #expect(values[Self.First.self] == 101)
        #expect(values[Self.Second.self] == 102)
    }

    @Test
    func `Keys without a test default fall back to their live value`() {
        let live = __Dependency.Values()
        let testing = __Dependency.Values.test

        #expect(live[Self.Default.self] == "default")
        #expect(testing[Self.Default.self] == live[Self.Default.self])
    }

    @Test
    func `Keys read their own storage`() {
        var values = __Dependency.Values()
        values[Self.First.self] = 42
        values[Self.Third.self] = "override"

        #expect(Self.read(Self.First.self, from: values) == 42)
        #expect(Self.read(Self.Third.self, from: values) == "override")
    }
}
