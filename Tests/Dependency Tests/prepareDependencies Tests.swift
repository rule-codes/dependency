import Standard_Library_Extensions_Test_Support
import Testing

@testable import Dependency

@Suite
struct `Prepare Tests` {
}

extension `Prepare Tests` {
    @Suite struct Test {
        @Suite struct Unit {}
        @Suite struct `Edge Case` {}
        @Suite struct Integration {}
    }
}

extension `Prepare Tests`.Test.Unit {
    @Test
    func `Sync preparation runs without error`() {
        let result = prepareDependencies { store in
            store.set(Simple.self, value: "prepared")
        } operation: {
            "completed"
        }

        #expect(result == "completed")
    }

    @Test(.hang)
    func `Async preparation runs without error`() async {
        let result = prepareDependencies { store in
            store.set(Simple.self, value: "async-prepared")
        } operation: {
            "async-completed"
        }

        #expect(result == "async-completed")
    }

    @Test
    func `Return value passes through`() {
        let result = prepareDependencies { _ in
        } operation: {
            42
        }

        #expect(result == 42)
    }

    @Test
    func `Store accepts values`() {
        prepareDependencies { store in

            store.set(Simple.self, value: "value1")
            store.set(
                API.self,
                value: API(
                    fetch: { _ in "test" },
                    update: { _, _ in }
                )
            )
        } operation: {

        }

        #expect(Bool(true))
    }
}

extension `Prepare Tests`.Test.`Edge Case` {
    @Test
    func `Empty preparation works`() {
        let result = prepareDependencies { _ in

        } operation: {
            "empty"
        }

        #expect(result == "empty")
    }

    @Test
    func `Nested preparations work`() {
        let result = prepareDependencies { store in
            store.set(Simple.self, value: "outer")
        } operation: {
            prepareDependencies { store in
                store.set(Simple.self, value: "inner")
            } operation: {
                "nested"
            }
        }

        #expect(result == "nested")
    }
}

extension `Prepare Tests`.Test.Integration {
    @Test
    func `withDependencies works inside prepareDependencies`() {
        prepareDependencies { _ in
        } operation: {
            withDependencies {
                $0[Simple.self] = "override"
            } operation: {
                let value = Dependency<Never>.Context.current[Simple.self]
                #expect(value == "override")
            }
        }
    }

    @Test
    func `Preparation store is accessible`() {
        prepareDependencies { store in
            store.set(Simple.self, value: "stored")

            let retrieved = store.get(Simple.self)
            #expect(retrieved == "stored")
        } operation: {

        }
    }

    @Test
    func `Current preparation store available in operation`() {
        prepareDependencies { store in
            store.set(Simple.self, value: "current")
        } operation: {

            let currentStore = __Dependency.Preparation.current
            #expect(currentStore != nil)

            if let store = currentStore {
                let value = store.get(Simple.self)
                #expect(value == "current")
            }
        }
    }
}
