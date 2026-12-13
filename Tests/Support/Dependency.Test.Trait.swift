#if canImport(Testing) && compiler(>=6)
    public import Testing
    public import Dependency

    @_documentation(visibility: private)
    public struct __DependencyTestTrait: TestScoping, TestTrait, SuiteTrait {

        let updateValues: @Sendable (inout __Dependency.Values) -> Void
    }

    extension __DependencyTestTrait {

        @TaskLocal static var isRoot = true

        public var isRecursive: Bool { true }

        // swift-linter:disable:next compound identifier
        // REASON: `provideScope(for:testCase:performing:)` is the requirement of Swift Testing's `TestScoping`.
        @concurrent public func provideScope(
            for test: Testing.Test,
            testCase: Testing.Test.Case?,
            // swift-linter:disable:next untyped throws
            // REASON: the signature of `TestScoping.provideScope`, which Swift Testing declares with untyped throws.
            performing function: @Sendable @concurrent () async throws -> Void
                // swift-linter:disable:next untyped throws
                // REASON: the signature of `TestScoping.provideScope`, which Swift Testing declares with untyped throws.
        ) async throws {
            let isRoot = Self.isRoot
            try await __DependencyContext.$root.withValue(
                isRoot ? __DependencyContext.Root() : __DependencyContext.root
            ) {
                try await __Dependency.Scope.with(
                    mode: .test,
                    { values in
                        if isRoot {
                            values = __Dependency.Values.test
                        }
                        values.mode = .test
                        updateValues(&values)
                    },
                    operation: {
                        try await Self.$isRoot.withValue(false) {
                            try await function()
                        }
                    }
                )
            }
        }
    }

    extension Dependency.Test {

        public typealias _Trait = __DependencyTestTrait
    }
#endif
