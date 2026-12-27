#if canImport(Testing) && compiler(>=6)
    public import Testing
    public import Dependency

    extension Trait where Self == __DependencyTestTrait {

        public static var dependencies: Self {
            Self { _ in }
        }

        public static func dependency<Value>(
            _ keyPath: any WritableKeyPath<__Dependency.Values, Value> & Sendable,
            _ value: @autoclosure @escaping @Sendable () -> Value
        ) -> Self {
            Self { $0[keyPath: keyPath] = value() }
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
            _ updateValues: @escaping @Sendable (inout __Dependency.Values) -> Void
        ) -> Self {
            Self(updateValues: updateValues)
        }
    }
#endif
