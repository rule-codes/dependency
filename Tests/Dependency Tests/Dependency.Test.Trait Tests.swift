#if canImport(Testing) && compiler(>=6)
    import Standard_Library_Extensions_Test_Support
    import Testing
    import Dependency
    import Dependency_Test_Support

    enum `Dependency.Test.Trait Tests` {}

    extension `Dependency.Test.Trait Tests` {
        @Suite(.dependencies)
        struct `Dependency Test Traits` {

            @Test
            func `dependencies trait sets test mode`() {
                Dependency<Never>.Test.assert(mode: .test)
            }

            @Test
            func `dependencies trait provides isolation`() {
                @Dependency(\.counting) var counting
                let client = counting
                #expect(client.increment() == 1)
                #expect(client.increment() == 2)
            }
        }
    }

    struct Tally {
        var count: Int
    }

    @available(*, unavailable)
    extension Tally: Sendable {}

    enum Counted: Dependency.Key {
        static var liveValue: Int { 0 }
    }

    extension Dependency.Values {
        var tally: Tally {
            get { Tally(count: self[Counted.self]) }
            set { self[Counted.self] = newValue.count }
        }
    }

    extension `Dependency.Test.Trait Tests` {
        @Suite(.dependencies)
        struct `Value Outside Sendable` {

            @Test(.dependency(\.tally, Tally(count: 4)))
            func `a property whose type is not Sendable is set by the trait and read`() {
                @Dependency(\.tally) var tally
                #expect(tally.count == 4)
            }
        }
    }

    struct Rehearsal: Dependency.Key.Test, Equatable {
        var count: Int
        static var testValue: Self { Self(count: 0) }
    }

    extension `Dependency.Test.Trait Tests` {
        @Suite(.dependencies)
        struct `Test Key Value Override` {

            @Test(.dependency(Rehearsal(count: 3)))
            func `a value of a test-only key that is its own value is set by the trait`() {
                @Dependency(Rehearsal.self) var rehearsal
                #expect(rehearsal == Rehearsal(count: 3))
            }
        }
    }

    extension `Dependency.Test.Trait Tests` {
        @Suite(.dependencies)
        struct `Single Dependency Override` {

            @Test(.dependency(\.simple, "trait-override"))
            func `dependency trait overrides via KeyPath`() {
                @Dependency(\.simple) var simple
                #expect(simple == "trait-override")
            }

            @Test(.dependency(\.intValue, 999))
            func `dependency trait overrides int value`() {
                @Dependency(\.intValue) var intValue
                #expect(intValue == 999)
            }

            @Test(.dependency(\.optionalValue, nil))
            func `dependency trait with nil optional`() {
                @Dependency(\.optionalValue) var optionalValue
                #expect(optionalValue == nil)
            }

            @Test(.dependency(\.optionalValue, "some-value"))
            func `dependency trait with some optional`() {
                @Dependency(\.optionalValue) var optionalValue
                #expect(optionalValue == "some-value")
            }
        }
    }

    extension `Dependency.Test.Trait Tests` {
        @Suite(.dependencies)
        struct `Multiple Dependencies Override` {

            @Test(
                .dependencies {
                    $0.simple = "multi-1"
                    $0.intValue = 42
                    $0.stringValue = "multi-2"
                }
            )
            func `dependencies closure overrides multiple values`() {
                @Dependency(\.simple) var simple
                @Dependency(\.intValue) var intValue
                @Dependency(\.stringValue) var stringValue

                #expect(simple == "multi-1")
                #expect(intValue == 42)
                #expect(stringValue == "multi-2")
            }

            @Test(
                .hang,
                .dependencies {
                    $0.api = .custom
                }
            )
            func `dependencies closure can override witness types`() async throws {
                @Dependency(\.api) var api
                let result = try await api.fetch(id: 1)
                #expect(result == "custom-fetch")
            }
        }
    }

    extension `Dependency.Test.Trait Tests` {
        @Suite(.dependencies)
        struct `Nested Suite Traits` {
        }
    }

    extension `Dependency.Test.Trait Tests`.`Nested Suite Traits` {
        @Suite(.dependency(\.simple, "outer"))
        struct `Edge Case` {

            @Test
            func `inherits outer override`() {
                @Dependency(\.simple) var simple
                #expect(simple == "outer")
            }

            @Test(.dependency(\.intValue, 123))
            func `can add additional override`() {
                @Dependency(\.simple) var simple
                @Dependency(\.intValue) var intValue
                #expect(simple == "outer")
                #expect(intValue == 123)
            }

            @Test(.dependency(\.simple, "inner"))
            func `can replace outer override`() {
                @Dependency(\.simple) var simple
                #expect(simple == "inner")
            }
        }
    }

    extension `Dependency.Test.Trait Tests` {
        @Suite(.dependencies)
        struct `Trait Isolation` {

            @Test
            func `test 1 - counting starts fresh`() {
                @Dependency(\.counting) var counting
                let client = counting
                #expect(client.increment() == 1)
                #expect(client.increment() == 2)
            }

            @Test
            func `test 2 - counting also starts fresh (isolated from test 1)`() {
                @Dependency(\.counting) var counting
                let client = counting
                #expect(client.increment() == 1)
                #expect(client.increment() == 2)
            }
        }
    }

    extension `Dependency.Test.Trait Tests` {
        @Suite(.dependencies)
        struct `Mode Resolution with Traits` {

            @Test
            func `uses testValue by default in trait scope`() {
                @Dependency(\.modeAware) var modeAware
                #expect(modeAware == "test-default")
            }

            @Test(.dependency(\.modeAware, "overridden"))
            func `override takes precedence over testValue`() {
                @Dependency(\.modeAware) var modeAware
                #expect(modeAware == "overridden")
            }
        }
    }

    extension __DependencyTestTrait {
        @Suite struct `L1 Scope` {
            @Suite struct Unit {}
            @Suite struct `Edge Case` {}
        }
    }

    extension __DependencyTestTrait.`L1 Scope`.Unit {
        @Test(.dependencies { $0[Lower.self] = "trait-l1-override" })
        func `provideScope pushes an L1-only override into scope`() {
            #expect(Dependency<Never>.Context.current[Lower.self] == "trait-l1-override")
        }
    }

    extension __DependencyTestTrait.`L1 Scope`.`Edge Case` {

        @Suite(.dependencies { $0[Lower.self] = "outer-l1" })
        struct `Nested L1 Override` {
            @Test
            func `outer scope sees the outer L1-only override`() {
                #expect(Dependency<Never>.Context.current[Lower.self] == "outer-l1")
            }

            @Suite(.dependencies { $0[Lower.self] = "inner-l1" })
            struct `Edge Case` {
                @Test
                func `inner scope sees its own L1-only override, not the outer one`() {
                    #expect(Dependency<Never>.Context.current[Lower.self] == "inner-l1")
                }
            }
        }
    }
#endif
