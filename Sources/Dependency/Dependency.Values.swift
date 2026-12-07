public import Ownership

extension __Dependency {

    public struct Values: Sendable {

        @usableFromInline
        internal var _storage: _Storage

        @usableFromInline
        internal var _preparedRef: __Dependency.Preparation.Store?

        @usableFromInline
        internal var _mode: __Dependency.Scope.Mode?

        @inlinable
        public init() {
            self._storage = _Storage()
            self._preparedRef = nil
            self._mode = nil
        }

        @usableFromInline
        internal init(preparedStore: __Dependency.Preparation.Store?) {
            self._storage = _Storage()
            self._preparedRef = preparedStore
            self._mode = nil
        }
    }
}

extension __Dependency.Values {

    @inlinable
    package mutating func _ensureUnique() {
        if !isKnownUniquelyReferenced(&_storage) {
            let newStorage = _Storage()

            var iter = unsafe _storage.dict.makeIterator()
            while let (key, ptr) = unsafe iter.next() {
                _ = unsafe Unmanaged<AnyObject>.fromOpaque(ptr).retain()
                unsafe newStorage.set(ptr, for: key)
            }
            _storage = newStorage
        }
    }

    /// The value these values hold for the key, when one was set.
    @usableFromInline
    internal func stored<K: __Dependency.Key.Test>(_ key: K.Type) -> K.Value?
    where K.Value: Copyable & Escapable {
        guard let ptr = unsafe _storage.dict[ObjectIdentifier(K.self)] else { return nil }
        return unsafe Unmanaged<Ownership.Immutable<K.Value>>.fromOpaque(ptr)
            .takeUnretainedValue()
            .value
    }

    @usableFromInline
    internal func value<K: __Dependency.Key>(for key: K.Type, mode: __Dependency.Scope.Mode) -> K.Value
    where K.Value: Copyable & Escapable {
        let id = ObjectIdentifier(K.self)

        if let ptr = unsafe _storage.dict[id] {
            return unsafe Unmanaged<Ownership.Immutable<K.Value>>.fromOpaque(ptr)
                .takeUnretainedValue()
                .value
        }

        if let prepared = _preparedRef?.get(K.self) {
            return prepared
        }

        switch mode {
        case .live:
            return K.liveValue

        case .preview:
            return K.previewValue

        case .test:
            return K.testValue
        }
    }

    @usableFromInline
    internal func value<K: __Dependency.Key.Test>(for key: K.Type, mode: __Dependency.Scope.Mode) -> K.Value
    where K.Value: Copyable & Escapable {
        let id = ObjectIdentifier(K.self)

        if let ptr = unsafe _storage.dict[id] {
            return unsafe Unmanaged<Ownership.Immutable<K.Value>>.fromOpaque(ptr)
                .takeUnretainedValue()
                .value
        }

        if let prepared = _preparedRef?.get(K.self) {
            return prepared
        }

        switch mode {
        case .live:

            __Dependency.Diagnostics.testDefaultServedInLive(K.self)
            return K.testValue

        case .test:
            return K.testValue

        case .preview:
            return K.previewValue
        }
    }

    @usableFromInline
    internal func withValue<K: __Dependency.Key, R>(
        for key: K.Type,
        mode: __Dependency.Scope.Mode,
        _ body: (borrowing K.Value) -> R
    ) -> R where K.Value: ~Copyable & Escapable {
        let id = ObjectIdentifier(K.self)

        if let ptr = unsafe _storage.dict[id] {
            return body(
                unsafe Unmanaged<Ownership.Immutable<K.Value>>.fromOpaque(ptr)
                    .takeUnretainedValue()
                    .value
            )
        }

        if let result = _preparedRef?.peek(K.self, body) {
            return result
        }

        return switch mode {
        case .live: body(K.liveValue)
        case .preview: body(K.previewValue)
        case .test: body(K.testValue)
        }
    }

    @usableFromInline
    internal func withDefaultValue<K: __Dependency.Key, R>(
        for key: K.Type,
        mode: __Dependency.Scope.Mode,
        _ body: (borrowing K.Value) -> R
    ) -> R where K.Value: ~Copyable & ~Escapable {
        switch mode {
        case .live: body(K.liveValue)
        case .preview: body(K.previewValue)
        case .test: body(K.testValue)
        }
    }

    @inlinable
    public subscript<K: __Dependency.Key>(key: K.Type) -> K.Value
    where K.Value: Copyable & Escapable {
        get {
            if let stored = stored(key) { return stored }
            return _scope { __Dependency.Scope[key] }
        }
        set {
            _ensureUnique()
            let id = ObjectIdentifier(K.self)

            if let oldPtr = unsafe _storage.dict[id] {
                unsafe Unmanaged<AnyObject>.fromOpaque(oldPtr).release()
            }

            let box = Ownership.Immutable(newValue)
            let ptr = unsafe UnsafeRawPointer(Unmanaged.passRetained(box).toOpaque())
            unsafe _storage.set(ptr, for: id)
        }
    }

    @inlinable
    public subscript<K: __Dependency.Key.Test>(key: K.Type) -> K.Value
    where K.Value: Copyable & Escapable {
        get {
            if let stored = stored(key) { return stored }
            return _scope { __Dependency.Scope[key] }
        }
        set {
            _ensureUnique()
            let id = ObjectIdentifier(K.self)

            if let oldPtr = unsafe _storage.dict[id] {
                unsafe Unmanaged<AnyObject>.fromOpaque(oldPtr).release()
            }

            let box = Ownership.Immutable(newValue)
            let ptr = unsafe UnsafeRawPointer(Unmanaged.passRetained(box).toOpaque())
            unsafe _storage.set(ptr, for: id)
        }
    }

    public mutating func set<K: __Dependency.Key>(_ key: K.Type, _ value: consuming K.Value)
    where K.Value: ~Copyable & Escapable {
        _ensureUnique()
        let id = ObjectIdentifier(K.self)

        if let oldPtr = unsafe _storage.dict[id] {
            unsafe Unmanaged<AnyObject>.fromOpaque(oldPtr).release()
        }

        let box = Ownership.Immutable(value)
        let ptr = unsafe UnsafeRawPointer(Unmanaged.passRetained(box).toOpaque())
        unsafe _storage.set(ptr, for: id)
    }

    @safe
    public func merging(_ other: __Dependency.Values) -> __Dependency.Values {
        var result = __Dependency.Values()

        result._preparedRef = other._preparedRef ?? self._preparedRef
        result._mode = other._mode ?? self._mode

        result._storage.copyFrom(_storage)

        result._storage.copyFrom(other._storage)
        return result
    }
}

extension __Dependency.Values {

    /// The mode these values resolve keys in when no scope sets one.
    public var mode: __Dependency.Scope.Mode? {
        get { _mode }
        set { _mode = newValue }
    }

    /// Whether these values resolve keys to their `testValue`.
    public var isTestContext: Bool {
        get { _mode == .test }
        set { _mode = newValue ? .test : .live }
    }

    /// Empty values in test mode: each key resolves to its `testValue`.
    public static var test: Self {
        var values = Self()
        values._mode = .test
        return values
    }
}
