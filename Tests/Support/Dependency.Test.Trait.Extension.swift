#if canImport(Testing) && compiler(>=6)
    public import Testing
    public import Dependency

    extension Trait where Self == __DependencyTestTrait {

        public static var dependencies: Self {
            Self { _ in }
        }

        public static func dependency<Value: Sendable>(
            _ keyPath: WritableKeyPath<__DependencyValues, Value>,
            _ value: @autoclosure @escaping @Sendable () -> Value
        ) -> Self {
            // SAFETY: never mutated after init. A key path to a computed property of `Dependency.Values` is not
            // inferred `Sendable`, but it captures nothing.
            nonisolated(unsafe) let keyPath = keyPath
            return Self { $0[keyPath: unsafe keyPath] = value() }
        }

        public static func dependency<Key: __Dependency.Key>(
            _ value: @autoclosure @escaping @Sendable () -> Key
        ) -> Self where Key.Value == Key {
            Self { $0[Key.self] = value() }
        }

        public static func dependency<Key: __Dependency.Key.Test>(
            _ value: @autoclosure @escaping @Sendable () -> Key
        ) -> Self where Key.Value == Key {
            Self { $0[Key.self] = value() }
        }

        public static func dependencies(
            _ updateValues: @escaping @Sendable (inout __DependencyValues) -> Void
        ) -> Self {
            Self(updateValues: updateValues)
        }
    }
#endif
