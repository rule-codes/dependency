import Synchronization

#if DEBUG && canImport(Testing)
    internal import Testing
#endif

extension __Dependency {

    internal enum Diagnostics {}
}

extension __Dependency.Diagnostics {

    // SAFETY: the synchronous @Dependency read that serves a test default in live mode records the key here, so it reports each key once; an actor would make that read async.
    private static let reported = Mutex<Set<ObjectIdentifier>>([])

    static func testDefaultServedInLive<K: __Dependency.Key.Test>(_ key: K.Type)
    where K.Value: Copyable & Escapable {
        let message = """
            [dependency] Test default served in live mode: key '\(K.self)' \
            (value: \(K.Value.self)) conforms only to __Dependency.Key.Test and was \
            resolved in live mode with no override or prepared value, so its \
            testValue stands in for the live behavior. Set the value where the \
            program starts, or give the key a __Dependency.Key conformance with a liveValue.
            """
        #if DEBUG
            // swift-linter:disable:next fatal error outside tests
            // REASON: The README's law: a test-only key resolved in live mode traps in a debug build. A key read through a subscript has no error channel, and the trap is the point.
            fatalError(message)
        #else
            let first = reported.withLock { $0.insert(ObjectIdentifier(K.self)).inserted }
            if first {
                print(message)
            }
        #endif
    }

    @TaskLocal
    internal static var sink: (@Sendable (String) -> Void)?

    static func writingRoot(_ root: __DependencyContext.Root) {
        #if DEBUG && canImport(Testing)
            guard root === __DependencyContext.Root.process, Testing.Test.current != nil else { return }
            let message = """
                [dependency] A test wrote a dependency to the process root, which every test without the \
                dependency trait shares. Add the trait to the test or its suite: @Test(.dependency(\\.key, value)).
                """
            if let sink {
                sink(message)
            } else {
                Testing.Issue.record(Testing.Comment(rawValue: message), severity: .warning)
            }
        #endif
    }
}
