import Synchronization

#if DEBUG && canImport(Glibc)
    internal import Glibc
#elseif DEBUG && canImport(Darwin)
    internal import Darwin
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

    static func writingRoot(_ root: __DependencyContext.Root) {
        #if DEBUG && (canImport(Glibc) || canImport(Darwin))
            guard root === __DependencyContext.Root.process else { return }
            guard let symbol = unsafe dlsym(nil, "dependency_test_support_process_root_write") else { return }
            unsafe unsafeBitCast(symbol, to: (@convention(c) () -> Void).self)()
        #endif
    }
}
