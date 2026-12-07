extension Dependency.Resolution {

    public struct Stack: Sendable {

        @usableFromInline
        internal var keys: [ObjectIdentifier]

        @usableFromInline
        internal init(keys: [ObjectIdentifier] = []) {
            self.keys = keys
        }
    }
}

extension Dependency.Resolution.Stack {

    @TaskLocal
    public static var current: Dependency.Resolution.Stack = Self()

    @inlinable
    public static func push<K: Dependency.Key, T>(
        _ key: K.Type,
        mode: Dependency.Scope.Mode,
        operation: () -> Result<T, Dependency.Resolution.Error>
    ) -> Result<T, Dependency.Resolution.Error> where K.Value: ~Copyable & ~Escapable {
        let id = ObjectIdentifier(key)
        var stack = current

        if stack.keys.contains(id) {
            let trace = Dependency.Resolution.Trace(stack: stack.keys + [id], mode: mode)
            return .failure(.cycle(trace: trace))
        }

        stack.keys.append(id)
        return $current.withValue(stack) {
            operation()
        }
    }

    @inlinable
    nonisolated(nonsending)
        public static func push<K: Dependency.Key, T>(
            _ key: K.Type,
            mode: Dependency.Scope.Mode,
            operation: nonisolated(nonsending) () async -> Result<T, Dependency.Resolution.Error>
        ) async -> Result<T, Dependency.Resolution.Error>
    where K.Value: ~Copyable & ~Escapable {
        let id = ObjectIdentifier(key)
        var stack = current

        if stack.keys.contains(id) {
            let trace = Dependency.Resolution.Trace(stack: stack.keys + [id], mode: mode)
            return .failure(.cycle(trace: trace))
        }

        stack.keys.append(id)
        return await $current.withValue(stack) {
            await operation()
        }
    }
}
