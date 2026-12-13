internal import Ownership
internal import Synchronization
public import _Concurrency

extension __DependencyContext {

    @safe
    public final class Root: Sendable {

        // swift-linter:disable:next lock without reason
        // REASON: every @Dependency read looks up the prepared values synchronously; an actor would make that read async.
        internal let values: Mutex<__Dependency.Values?>

        // swift-linter:disable:next lock without reason
        // REASON: every @Dependency read of a default looks up its entry synchronously; an actor would make that read async.
        internal let defaults: Mutex<[Slot: Entry]>

        public let mode: __Dependency.Scope.Mode

        public init(mode: __Dependency.Scope.Mode = .live) {
            self.mode = mode
            self.values = Mutex(nil)
            self.defaults = Mutex([:])
        }

        deinit {
            let entries = defaults.withLock { $0 }
            for entry in entries.values {
                if case .kept(let address) = entry, let pointer = unsafe UnsafeRawPointer(bitPattern: address) {
                    unsafe Unmanaged<AnyObject>.fromOpaque(pointer).release()
                }
            }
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
    private static var evaluating: [Slot] = []

    public func keeps<K: __Dependency.Key.Test>(_ key: K.Type, mode: __Dependency.Scope.Mode) -> Bool {
        defaults.withLock { entries in
            if case .kept = entries[Slot(key: ObjectIdentifier(K.self), mode: mode)] { true } else { false }
        }
    }

    public func clear() {
        values.withLock { $0 = nil }
        let dropped: [UInt] = defaults.withLock { entries in
            var addresses: [UInt] = []
            addresses.reserveCapacity(entries.count)
            for (slot, entry) in entries {
                if case .kept(let address) = entry {
                    addresses.append(address)
                    entries[slot] = nil
                }
            }
            return addresses
        }
        for address in dropped {
            if let pointer = unsafe UnsafeRawPointer(bitPattern: address) {
                unsafe Unmanaged<AnyObject>.fromOpaque(pointer).release()
            }
        }
    }

    internal func prepared<K: __Dependency.Key.Test>(_ key: K.Type) -> K.Value?
    where K.Value: Copyable & Escapable {
        values.withLock { $0 }?.stored(key)
    }

    internal func prepared<K: __Dependency.Key.Test, R>(
        _ key: K.Type,
        _ body: (borrowing K.Value) -> R
    ) -> R? where K.Value: ~Copyable & Escapable {
        guard let prepared = values.withLock({ $0 }),
            let pointer = unsafe prepared._storage.dict[ObjectIdentifier(K.self)]
        else { return nil }
        return body(
            unsafe Unmanaged<Ownership.Immutable<K.Value>>.fromOpaque(pointer)
                .takeUnretainedValue()
                .value
        )
    }

    internal func kept<K: __Dependency.Key.Test>(
        _ key: K.Type,
        mode: __Dependency.Scope.Mode,
        _ make: () -> K.Value
    ) -> Ownership.Immutable<K.Value> where K.Value: Copyable & Escapable {
        let slot = Slot(key: ObjectIdentifier(K.self), mode: mode)
        while true {
            let (found, claim): (Entry?, Pending?) = defaults.withLock { entries in
                guard let entry = entries[slot] else {
                    let claim = Pending()
                    entries[slot] = .evaluating(claim)
                    return (nil, claim)
                }
                if case .kept(let address) = entry, let pointer = unsafe UnsafeRawPointer(bitPattern: address) {
                    _ = unsafe Unmanaged<AnyObject>.fromOpaque(pointer).retain()
                }
                return (entry, nil)
            }
            switch found {
            case .kept(let address):
                guard let pointer = unsafe UnsafeRawPointer(bitPattern: address) else { continue }
                return unsafe Unmanaged<Ownership.Immutable<K.Value>>.fromOpaque(pointer).takeRetainedValue()

            case .evaluating(let pending):
                if Self.evaluating.contains(slot) {
                    // swift-linter:disable:next fatal error outside tests
                    // REASON: a default that reads its own key has no value to give; a key read through a subscript has no error channel, and waiting for itself would never end.
                    fatalError(
                        """
                        [dependency] The default of key '\(K.self)' in \(mode) mode reads '\(K.self)' while it is \
                        being evaluated. Set the value in a scope, or remove the read from the default.
                        """
                    )
                }
                if let box = pending.made.withLock({ $0 }) as? Ownership.Immutable<K.Value> {
                    return box
                }

            case nil:
                guard let claim else { continue }
                return claim.made.withLock { made in
                    let box = Self.$evaluating.withValue(Self.evaluating + [slot]) {
                        Ownership.Immutable(make())
                    }
                    let address = unsafe UInt(bitPattern: Unmanaged.passRetained(box).toOpaque())
                    defaults.withLock { $0[slot] = .kept(address) }
                    made = box
                    return box
                }
            }
        }
    }
}
