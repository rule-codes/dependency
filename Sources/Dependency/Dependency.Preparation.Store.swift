internal import Ownership
import Synchronization

extension __Dependency.Preparation {

    public final class Store: Sendable {

        // SAFETY: the prepared values are read synchronously by every @Dependency read inside the preparation; an actor would make that read async.
        private let storage: Mutex<[ObjectIdentifier: __Dependency.Kept]>

        public init() {
            self.storage = Mutex([:])
        }
    }
}

extension __Dependency.Preparation.Store {

    private func box<K: __Dependency.Key.Test>(_ key: K.Type) -> Ownership.Immutable<K.Value>?
    where K.Value: ~Copyable & Escapable {
        guard let object = storage.withLock({ $0[ObjectIdentifier(K.self)] }) else { return nil }
        return __Dependency.Values.unboxed(object, key)
    }

    public func get<K: __Dependency.Key.Test>(_ key: K.Type) -> K.Value?
    where K.Value: Copyable & Escapable {
        box(key)?.value
    }

    public func peek<K: __Dependency.Key.Test, R>(
        _ key: K.Type,
        _ body: (borrowing K.Value) -> R
    ) -> R? where K.Value: ~Copyable & Escapable {
        guard let box = box(key) else { return nil }
        return body(box.value)
    }

    public func set<K: __Dependency.Key.Test>(_ key: K.Type, value: consuming K.Value)
    where K.Value: ~Copyable & Escapable {
        let box = __Dependency.keeping(Ownership.Immutable(value))
        storage.replace { $0.updateValue(box, forKey: ObjectIdentifier(K.self)) }
    }

    @discardableResult
    public func remove<K: __Dependency.Key.Test>(_ key: K.Type) -> K.Value?
    where K.Value: Copyable & Escapable {
        guard let object = storage.withLock({ $0.removeValue(forKey: ObjectIdentifier(K.self)) }) else { return nil }
        return withExtendedLifetime(object) { __Dependency.Values.unboxed(object, key).value }
    }
}
