extension __Dependency {

    /// The values and the mode in scope for the current task.
    public struct Scope: Sendable {

        public var values: Values

        public var mode: Mode

        @usableFromInline
        internal init(values: Values, mode: Mode) {
            self.values = values
            self.mode = mode
        }
    }
}

extension __Dependency.Scope {

    @TaskLocal
    private static var _bound: __Dependency.Scope = Self(values: __Dependency.Values(), mode: .live)

    private static var _current: __Dependency.Scope {
        var scope = _bound
        scope.values._mode = scope.mode
        if let store = __Dependency.Preparation.store {
            scope.values._preparedRef = store
        }
        return scope
    }
}

extension __Dependency.Scope {

    public static var current: __Dependency.Values {
        _current.values
    }

    public static var mode: Mode {
        _current.mode
    }
}

extension __Dependency.Scope {

    public static subscript<K: __Dependency.Key>(key: K.Type) -> K.Value
    where K.Value: Copyable & Escapable {
        let scope = _current
        return scope.values.value(for: key, mode: scope.mode)
    }

    public static subscript<K: __Dependency.Key.Test>(key: K.Type) -> K.Value
    where K.Value: Copyable & Escapable {
        let scope = _current
        return scope.values.value(for: key, mode: scope.mode)
    }

    public static func value<K: __Dependency.Key>(
        _ key: K.Type
    ) -> Result<K.Value, __Dependency.Resolution.Error> where K.Value: Copyable & Escapable {
        let scope = _current
        return .success(scope.values.value(for: key, mode: scope.mode))
    }

    public static func peek<K: __Dependency.Key, R>(
        _ key: K.Type,
        _ body: (borrowing K.Value) -> R
    ) -> R where K.Value: ~Copyable & Escapable {
        let scope = _current
        return scope.values.withValue(for: key, mode: scope.mode, body)
    }

    /// Resolves a key whose value may be nonescapable from the mode's default only.
    ///
    /// A scope cannot hold a nonescapable value, so scope overrides and prepared values are not
    /// consulted. Code generic over `K.Value: ~Escapable` reaches this overload even when the
    /// concrete value is escapable and overridden; constrain `K.Value: Escapable` to see overrides.
    public static func peek<K: __Dependency.Key, R>(
        _ key: K.Type,
        _ body: (borrowing K.Value) -> R
    ) -> R where K.Value: ~Copyable & ~Escapable {
        let scope = _current
        return scope.values.withDefaultValue(for: key, mode: scope.mode, body)
    }
}

extension __Dependency.Scope {

    /// The scope an operation runs in: the bound one, with `modify` applied to its values. The mode is `mode` when
    /// given, else the mode `modify` set on the values, else the bound one.
    private static func bound(mode: Mode?, _ modify: (inout __Dependency.Values) -> Void) -> Self {
        var scope = _bound
        let before = scope.values._mode
        modify(&scope.values)
        if let mode {
            scope.mode = mode
        } else if scope.values._mode != before, let changed = scope.values._mode {
            scope.mode = changed
        }
        scope.values._mode = scope.mode
        return scope
    }

    public static func with<T, E: Swift::Error>(
        mode: Mode? = nil,
        _ modify: (inout __Dependency.Values) -> Void = { _ in },
        operation: () throws(E) -> T
    ) throws(E) -> T {
        let scope = bound(mode: mode, modify)
        let result: Result<T, E> = $_bound.withValue(
            scope,
            operation: {
                do throws(E) {
                    return .success(try operation())
                } catch {
                    return .failure(error)
                }
            }
        )
        return try result.get()
    }

    nonisolated(nonsending)
        public static func with<T, E: Swift::Error>(
            mode: Mode? = nil,
            _ modify: (inout __Dependency.Values) -> Void = { _ in },
            operation: nonisolated(nonsending) () async throws(E) -> T
        ) async throws(E) -> T
    {
        let scope = bound(mode: mode, modify)
        let result: Result<T, E> = await $_bound.withValue(
            scope,
            operation: {
                do throws(E) {
                    return .success(try await operation())
                } catch {
                    return .failure(error)
                }
            }
        )
        return try result.get()
    }
}
