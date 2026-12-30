internal import Ownership
internal import Synchronization
public import _Concurrency

extension __DependencyContext {

    public final class Root: Sendable {

        // SAFETY: every @Dependency read looks up the prepared values synchronously; an actor would make that read async.
        internal let values: Mutex<__Dependency.Values?>

        // SAFETY: every @Dependency read of a default looks up its entry synchronously; an actor would make that read async.
        internal let defaults: Mutex<[Slot: Entry]>

        public let mode: __Dependency.Scope.Mode

        public init(mode: __Dependency.Scope.Mode = .live) {
            self.mode = mode
            self.values = Mutex(nil)
            self.defaults = Mutex([:])
        }
    }
}

extension __DependencyContext.Root {

    public static let process = __DependencyContext.Root()
}

extension __DependencyContext {

    @TaskLocal
    public static var root: Root = .process
}

extension __DependencyContext.Root {

    @TaskLocal
    private static var evaluating: [Evaluation] = []

    public func keeps<K: __Dependency.Key.Test>(_ key: K.Type, mode: __Dependency.Scope.Mode) -> Bool {
        kept(Slot(key: ObjectIdentifier(K.self), mode: mode)) != nil
    }

    public func clear() {
        values.replace { $0.take() }
        defaults.replace { entries in
            let before = entries
            entries = entries.filter { slot in
                if case .evaluating = slot.value { true } else { false }
            }
            return before
        }
    }

    private func kept(_ slot: Slot) -> __Dependency.Kept? {
        defaults.withLock { entries in
            if case .kept(let object) = entries[slot] { object } else { nil }
        }
    }

    internal func bound<T>(_ operation: () -> T) -> T {
        guard self !== __DependencyContext.root else { return operation() }
        return __DependencyContext.$root.bind(self, operation)
    }

    nonisolated(nonsending)
        internal func bound<T>(_ operation: nonisolated(nonsending) () async -> T) async -> T
    {
        guard self !== __DependencyContext.root else { return await operation() }
        return await __DependencyContext.$root.withValue(self, operation: operation)
    }

    internal func prepared<K: __Dependency.Key.Test>(_ key: K.Type) -> K.Value?
    where K.Value: Copyable & Escapable {
        values.withLock { $0 }?.stored(key)
    }

    internal func prepared<K: __Dependency.Key.Test, R>(
        _ key: K.Type,
        _ body: (borrowing K.Value) -> R
    ) -> R? where K.Value: ~Copyable & Escapable {
        guard let box = values.withLock({ $0 })?.box(key) else { return nil }
        return body(box.value)
    }

    internal func kept<K: __Dependency.Key.Test>(
        _ key: K.Type,
        mode: __Dependency.Scope.Mode
    ) -> Ownership.Immutable<K.Value>? where K.Value: Copyable & Escapable {
        kept(Slot(key: ObjectIdentifier(K.self), mode: mode)).map { __Dependency.Values.unboxed($0, key) }
    }

    internal func kept<K: __Dependency.Key.Test>(
        _ key: K.Type,
        mode: __Dependency.Scope.Mode,
        _ make: () -> K.Value
    ) -> Ownership.Immutable<K.Value> where K.Value: Copyable & Escapable {
        let slot = Slot(key: ObjectIdentifier(K.self), mode: mode)
        while true {
            let (entry, isNew): (Entry, Bool) = defaults.withLock { entries in
                if let entry = entries[slot] { return (entry, false) }
                let entry = Entry.evaluating(Pending())
                entries[slot] = entry
                return (entry, true)
            }
            switch entry {
            case .kept(let object):
                return __Dependency.Values.unboxed(object, key)

            case .evaluating(let pending) where isNew:
                return pending.made.withLock { made in
                    let box = Self.$evaluating.bind(Self.evaluating + [Evaluation(pending)]) {
                        Ownership.Immutable(make())
                    }
                    let kept = __Dependency.keeping(box)
                    defaults.withLock { $0[slot] = .kept(kept) }
                    made = kept
                    return box
                }

            case .evaluating(let pending):
                if Self.evaluating.contains(where: { $0.isRunning(pending) }) {
                    // swift-linter:disable:next fatal error outside tests
                    // REASON: a default that reads its own key has no value to give; a key read through a subscript has no error channel, and waiting for itself would never end.
                    fatalError(
                        """
                        [dependency] The default of key '\(K.self)' in \(mode) mode reads '\(K.self)' while it is \
                        being evaluated. Set the value in a scope, or remove the read from the default.
                        """
                    )
                }
                if let object = pending.made.withLock({ $0 }) {
                    return __Dependency.Values.unboxed(object, key)
                }
            }
        }
    }
}
