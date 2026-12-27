import Dependency
import Synchronization
import Testing

@Suite
struct `Dependency.Preparation.Store Tests` {

    enum Name: Dependency.Key {
        static var liveValue: String { "live" }
    }

    struct Token: ~Copyable, Sendable {
        let id: Int
    }

    final class Reader: Sendable {
        let log: Log

        init(_ log: Log) { self.log = log }

        deinit { log.append(__Dependency.Scope[Name.self]) }
    }

    final class Log: Sendable {
        // SAFETY: a deinit writes here, and a deinit cannot wait for an actor.
        private let entries = Mutex<[String]>([])

        var all: [String] { entries.withLock { $0 } }

        func append(_ entry: String) { entries.withLock { $0.append(entry) } }
    }

    enum Held: Dependency.Key {
        static var liveValue: Reader { Reader(Log()) }
    }
}

extension `Dependency.Preparation.Store Tests`.Token {
    enum Key: Dependency.Key {
        static var liveValue: `Dependency.Preparation.Store Tests`.Token { .init(id: 1) }
        static var testValue: `Dependency.Preparation.Store Tests`.Token { .init(id: 2) }
        static var previewValue: `Dependency.Preparation.Store Tests`.Token { .init(id: 3) }
    }
}

extension `Dependency.Preparation.Store Tests` {

    @Test
    func `A store gives back what was set last, until it is removed`() {
        let store = __Dependency.Preparation.Store()
        #expect(store.get(Name.self) == nil)
        #expect(store.remove(Name.self) == nil)

        store.set(Name.self, value: "first")
        store.set(Name.self, value: "second")
        #expect(store.get(Name.self) == "second")
        #expect(store.peek(Name.self) { $0.count } == 6)

        #expect(store.remove(Name.self) == "second")
        #expect(store.get(Name.self) == nil)
        #expect(store.peek(Name.self) { $0.count } == nil)
    }

    @Test
    func `A closure that peeks at a prepared value can read another prepared value`() {
        let read = prepareDependencies {
            $0.set(Token.Key.self, value: Token(id: 7))
            $0.set(Name.self, value: "prepared")
        } operation: {
            __Dependency.Scope.peek(Token.Key.self) { "\($0.id) \(__Dependency.Scope[Name.self])" }
        }

        #expect(read == "7 prepared")
    }

    @Test
    func `A prepared value that is replaced can read a dependency as it goes`() {
        let log = Log()
        prepareDependencies {
            $0.set(Name.self, value: "prepared")
            $0.set(Held.self, value: Reader(log))
        } operation: {
            __Dependency.Preparation.current?.set(Held.self, value: Reader(Log()))
            #expect(log.all == ["prepared"])
        }
    }

    @Test
    func `A prepared value that is removed can read a dependency as it goes`() {
        let log = Log()
        prepareDependencies {
            $0.set(Name.self, value: "prepared")
            $0.set(Held.self, value: Reader(log))
        } operation: {
            __Dependency.Preparation.current?.remove(Held.self)
            #expect(log.all == ["prepared"])
        }
    }

    @Test
    func `A store lets go of its values when it goes`() {
        let log = Log()
        do {
            let store = __Dependency.Preparation.Store()
            store.set(Held.self, value: Reader(log))
            #expect(log.all.isEmpty)
        }

        #expect(log.all.count == 1)
    }
}
