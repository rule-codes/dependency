internal import _Concurrency
extension __Dependency {

    @frozen public struct Scope: Sendable {

        public var values: Values

        public var mode: Mode

        @usableFromInline
        internal var chosen: Bool

        @usableFromInline
        internal init(values: Values, mode: Mode, chosen: Bool = false) {
            self.values = values
            self.mode = mode
            self.chosen = chosen
        }
    }
}

extension __Dependency.Scope {

    @TaskLocal
    private static var _bound: __Dependency.Scope?

    private static var _base: __Dependency.Scope {
        _bound ?? Self(values: __Dependency.Values.empty, mode: __DependencyContext.root.mode)
    }

    private static var _current: __Dependency.Scope {
        var scope = _base
        scope.values._mode = scope.mode
        scope.values._chosen = scope.chosen
        if let store = __Dependency.Preparation.store {
            scope.values._preparedRef = store
        }
        return scope
    }

    @usableFromInline
    internal static var carried: __Dependency.Values {
        var values = _current.values
        values._root = values._root ?? __DependencyContext.root
        return values
    }
}

extension __Dependency.Scope {

    public static var current: __Dependency.Values {
        _current.values
    }

    public static var mode: Mode {
        _current.mode
    }

    public static var chosen: Mode? {
        let scope = _base
        return scope.chosen ? scope.mode : nil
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
    ) -> R where K.Value: Copyable & Escapable {
        body(self[key])
    }

    public static func peek<K: __Dependency.Key, R>(
        _ key: K.Type,
        _ body: (borrowing K.Value) -> R
    ) -> R where K.Value: ~Copyable & Escapable {
        let scope = _current
        return scope.values.withValue(for: key, mode: scope.mode, body)
    }

    public static func peek<K: __Dependency.Key, R>(
        _ key: K.Type,
        _ body: (borrowing K.Value) -> R
    ) -> R where K.Value: ~Copyable & ~Escapable {
        let scope = _current
        return scope.values.withDefaultValue(for: key, mode: scope.mode, body)
    }
}

extension __Dependency.Scope {

    private static func bound(mode: Mode?, _ modify: (inout __Dependency.Values) -> Void) -> Self {
        var scope = _base
        scope.values._mode = scope.mode
        scope.values._chosen = scope.chosen
        modify(&scope.values)
        if let mode {
            scope.mode = mode
            scope.chosen = true
        } else if let carried = scope.values._mode {
            scope.mode = carried
            scope.chosen = scope.values._chosen
        }
        scope.values._mode = scope.mode
        scope.values._chosen = scope.chosen
        return scope
    }

    public static func with<T, E: Swift::Error>(
        mode: Mode? = nil,
        _ modify: (inout __Dependency.Values) -> Void = { _ in },
        operation: () throws(E) -> T
    ) throws(E) -> T {
        let scope = bound(mode: mode, modify)
        let result: Result<T, E> = __DependencyContext.$root.withValue(
            scope.values._root ?? __DependencyContext.root
        ) {
            $_bound.withValue(
                scope,
                operation: {
                    do throws(E) {
                        return .success(try operation())
                    } catch {
                        return .failure(error)
                    }
                }
            )
        }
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
        let result: Result<T, E> = await __DependencyContext.$root.withValue(
            scope.values._root ?? __DependencyContext.root
        ) {
            await $_bound.withValue(
                scope,
                operation: {
                    do throws(E) {
                        return .success(try await operation())
                    } catch {
                        return .failure(error)
                    }
                }
            )
        }
        return try result.get()
    }
}
