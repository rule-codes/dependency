public import _Concurrency
extension __Dependency.Resolution {

    @frozen public struct Stack: Sendable {

        @usableFromInline
        internal var keys: [ObjectIdentifier]

        @usableFromInline
        internal init(keys: [ObjectIdentifier] = []) {
            self.keys = keys
        }
    }
}

extension __Dependency.Resolution.Stack {

    @TaskLocal
    public static var current: __Dependency.Resolution.Stack = Self()

    @inlinable
    public static func push<K: __Dependency.Key, T>(
        _ key: K.Type,
        mode: __Dependency.Scope.Mode,
        operation: () -> Result<T, __Dependency.Resolution.Error>
    ) -> Result<T, __Dependency.Resolution.Error> where K.Value: ~Copyable & ~Escapable {
        let id = ObjectIdentifier(key)
        var stack = current

        if stack.keys.contains(id) {
            let trace = __Dependency.Resolution.Trace(stack: stack.keys + [id], mode: mode)
            return .failure(.cycle(trace: trace))
        }

        stack.keys.append(id)
        return $current.withValue(stack) {
            operation()
        }
    }

    @inlinable
    nonisolated(nonsending)
        public static func push<K: __Dependency.Key, T>(
            _ key: K.Type,
            mode: __Dependency.Scope.Mode,
            operation: nonisolated(nonsending) () async -> Result<T, __Dependency.Resolution.Error>
        ) async -> Result<T, __Dependency.Resolution.Error>
    where K.Value: ~Copyable & ~Escapable {
        let id = ObjectIdentifier(key)
        var stack = current

        if stack.keys.contains(id) {
            let trace = __Dependency.Resolution.Trace(stack: stack.keys + [id], mode: mode)
            return .failure(.cycle(trace: trace))
        }

        stack.keys.append(id)
        return await $current.withValue(stack) {
            await operation()
        }
    }
}
