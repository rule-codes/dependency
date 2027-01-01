import Dependency
import Standard_Library_Extensions_Test_Support
import Testing

extension `Dependency Tests` {
    @Suite
    struct `A scope says which mode was set` {
        enum Name: Dependency.Key {
            static var liveValue: String { "live" }
            static var testValue: String { "test" }
        }

        static func root<T>(
            mode: __Dependency.Scope.Mode = .live,
            _ operation: () throws -> T
        ) rethrows -> T {
            try __DependencyContext.$root.withValue(__DependencyContext.Root(mode: mode), operation: operation)
        }
    }
}

extension `Dependency Tests`.`A scope says which mode was set` {
    @Test
    func `No mode is chosen outside any scope, whatever the mode of the root`() {
        Self.root { #expect(__Dependency.Scope.chosen == nil) }
        Self.root(mode: .test) {
            #expect(__Dependency.Scope.mode == .test)
            #expect(__Dependency.Scope.chosen == nil)
        }
    }

    @Test
    func `A scope with a mode chooses it, also when it is the mode of the root`() {
        Self.root {
            __Dependency.Scope.with(mode: .live) {
                #expect(__Dependency.Scope.chosen == .live)
            }
            __Dependency.Scope.with(mode: .preview) {
                #expect(__Dependency.Scope.chosen == .preview)
            }
        }
    }

    @Test
    func `A scope that sets the mode on its values chooses it`() {
        Self.root {
            withDependencies {
                $0.context = .test
            } operation: {
                #expect(__Dependency.Scope.chosen == .test)
            }
            __Dependency.Scope.with {
                $0.mode = .live
            } operation: {
                #expect(__Dependency.Scope.chosen == .live)
            }
        }
    }

    @Test
    func `Merging keeps whether the mode was chosen with the side the mode comes from`() {
        Self.root {
            var chosen = __Dependency.Values()
            chosen.mode = .live
            let plain = __Dependency.Values()
            let inherited = __Dependency.Scope.current

            __Dependency.Scope.with({ $0 = chosen.merging(plain) }, operation: { #expect(__Dependency.Scope.chosen == .live) })
            __Dependency.Scope.with({ $0 = plain.merging(chosen) }, operation: { #expect(__Dependency.Scope.chosen == .live) })
            __Dependency.Scope.with({ $0 = chosen.merging(inherited) }, operation: { #expect(__Dependency.Scope.chosen == nil) })
        }
    }

    @Test
    func `A scope that sets no mode chooses none`() {
        Self.root(mode: .test) {
            __Dependency.Scope.with {
                $0[Name.self] = "scoped"
            } operation: {
                #expect(__Dependency.Scope.mode == .test)
                #expect(__Dependency.Scope.chosen == nil)
            }
            withDependencies {
                $0[Name.self] = "scoped"
            } operation: {
                #expect(__Dependency.Scope.chosen == nil)
                #expect(__Dependency.Scope[Name.self] == "scoped")
            }
        }
    }

    @Test
    func `A nested scope keeps the chosen mode, and a read of a default does not choose one`() {
        Self.root {
            __Dependency.Scope.with(mode: .test) {
                __Dependency.Scope.with {
                    $0[Name.self] = "scoped"
                } operation: {
                    #expect(__Dependency.Scope.chosen == .test)
                }
            }
            #expect(__Dependency.Values()[Name.self] == "live")
            #expect(__Dependency.Scope.chosen == nil)
        }
    }

    @Test
    func `Escaped values bring back whether their mode was chosen`() {
        Self.root {
            let unchosen = withEscapedDependencies { $0 }
            let chosen = __Dependency.Scope.with(mode: .test) { withEscapedDependencies { $0 } }
            __Dependency.Scope.with(mode: .preview) {
                chosen.yield { #expect(__Dependency.Scope.chosen == .test) }
            }
            unchosen.yield { #expect(__Dependency.Scope.chosen == nil) }
        }
    }

    @Test
    func `Values say whether they hold a key`() {
        var values = __Dependency.Values()
        #expect(!values.contains(Name.self))
        _ = values[Name.self]
        #expect(!values.contains(Name.self))
        values[Name.self] = "set"
        #expect(values.contains(Name.self))
        #expect(!__Dependency.Values().contains(Name.self))
        #expect(__Dependency.Values().merging(values).contains(Name.self))
    }

    @Test
    func `A root says whether it keeps a default`() {
        let root = __DependencyContext.Root()
        __DependencyContext.$root.withValue(root) {
            #expect(!root.keeps(Name.self, mode: .live))
            _ = __Dependency.Scope.with {
                $0[Name.self] = "scoped"
            } operation: {
                __Dependency.Scope[Name.self]
            }
            #expect(!root.keeps(Name.self, mode: .live))
            _ = __Dependency.Scope[Name.self]
            #expect(root.keeps(Name.self, mode: .live))
            #expect(!root.keeps(Name.self, mode: .test))
            root.clear()
            #expect(!root.keeps(Name.self, mode: .live))
        }
    }

    @Test(.hang)
    func `The root of the process is the root where none is bound`() async {
        let unbound = await Task.detached { __DependencyContext.root }.value
        #expect(unbound === __DependencyContext.Root.process)
        Self.root { #expect(__DependencyContext.root !== __DependencyContext.Root.process) }
    }
}
