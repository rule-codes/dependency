internal import Ownership
import Synchronization

extension __Dependency.Preparation {

    @safe
    public final class Store: Sendable {

        // swift-linter:disable:next lock without reason
        // REASON: the prepared values are read synchronously by every @Dependency read inside the preparation; an actor would make that read async.
        private let storage: Mutex<[ObjectIdentifier: UnsafeRawPointer]>

        public init() {
            unsafe self.storage = Mutex([:])
        }

        deinit {
            unsafe storage.withLock { storage in
                var iter = unsafe storage.values.makeIterator()
                while let ptr = unsafe iter.next() {
                    unsafe Unmanaged<AnyObject>.fromOpaque(ptr).release()
                }
            }
        }
    }
}

extension __Dependency.Preparation.Store {

    public func get<K: __Dependency.Key.Test>(_ key: K.Type) -> K.Value?
    where K.Value: Copyable & Escapable {
        unsafe storage.withLock { storage in
            let id = ObjectIdentifier(K.self)
            guard let ptr = unsafe storage[id] else {
                return nil
            }
            return unsafe Unmanaged<Ownership.Immutable<K.Value>>.fromOpaque(ptr)
                .takeUnretainedValue()
                .value
        }
    }

    public func peek<K: __Dependency.Key.Test, R>(
        _ key: K.Type,
        _ body: (borrowing K.Value) -> R
    ) -> R? where K.Value: ~Copyable & Escapable {
        unsafe storage.withLock { storage in
            let id = ObjectIdentifier(K.self)
            guard let ptr = unsafe storage[id] else { return nil }
            return body(
                unsafe Unmanaged<Ownership.Immutable<K.Value>>.fromOpaque(ptr)
                    .takeUnretainedValue()
                    .value
            )
        }
    }

    public func set<K: __Dependency.Key.Test>(_ key: K.Type, value: consuming K.Value)
    where K.Value: ~Copyable & Escapable {

        let address = unsafe UInt(
            bitPattern: Unmanaged.passRetained(Ownership.Immutable(value)).toOpaque()
        )
        unsafe storage.withLock { storage in
            let id = ObjectIdentifier(K.self)

            if let oldPtr = unsafe storage[id] {
                unsafe Unmanaged<AnyObject>.fromOpaque(oldPtr).release()
            }

            unsafe storage[id] = UnsafeRawPointer(bitPattern: address)
        }
    }

    @discardableResult
    public func remove<K: __Dependency.Key.Test>(_ key: K.Type) -> K.Value?
    where K.Value: Copyable & Escapable {
        unsafe storage.withLock { storage in
            let id = ObjectIdentifier(K.self)
            guard let ptr = unsafe storage.removeValue(forKey: id) else {
                return nil
            }
            let box = unsafe Unmanaged<Ownership.Immutable<K.Value>>.fromOpaque(ptr)
                .takeRetainedValue()
            return box.value
        }
    }
}
