#if canImport(Testing) && compiler(>=6)
    internal import Testing

    public enum `Process Root Write` {

        @TaskLocal
        public static var sink: (@Sendable (String) -> Void)?

        public static func notice() {
            guard Testing.Test.current != nil else { return }
            let message = """
                [dependency] A test wrote a dependency to the process root, which every test without the \
                dependency trait shares. Add the trait to the test or its suite: @Test(.dependency(\\.key, value)).
                """
            if let sink = `Process Root Write`.sink {
                sink(message)
            } else {
                Testing.Issue.record(Testing.Comment(rawValue: message), severity: .warning)
            }
        }
    }

    // swift-linter:disable:next compound identifier
    // REASON: The library finds this symbol by its C name, so the global function carries it.
    @_cdecl("dependency_test_support_process_root_write")
    public func __dependencyTestSupportProcessRootWrite() {
        `Process Root Write`.notice()
    }
#endif
