public import Ownership

extension Dependency {

    public struct Values: Sendable {

        @usableFromInline
        internal var _storage: _Storage

        @usableFromInline
        internal var _preparedRef: Dependency.Preparation.Store?

        @usableFromInline
        internal var _mode: Dependency.Scope.Mode?

        @inlinable
        public init() {
            self._storage = _Storage()
            self._preparedRef = nil
            self._mode = nil
        }

        @usableFromInline
        internal init(preparedStore: Dependency.Preparation.Store?) {
            self._storage = _Storage()
            self._preparedRef = preparedStore
            self._mode = nil
        }
    }
}

extension Dependency.Values {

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

    @usableFromInline
    internal func value<K: Dependency.Key>(for key: K.Type, mode: Dependency.Scope.Mode) -> K.Value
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
    internal func value<K: Dependency.Key.Test>(for key: K.Type, mode: Dependency.Scope.Mode) -> K.Value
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

            Dependency.Diagnostics.testDefaultServedInLive(K.self)
            return K.testValue

        case .test:
            return K.testValue

        case .preview:
            return K.previewValue
        }
    }

    @usableFromInline
    internal func withValue<K: Dependency.Key, R>(
        for key: K.Type,
        mode: Dependency.Scope.Mode,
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
    internal func withDefaultValue<K: Dependency.Key, R>(
        for key: K.Type,
        mode: Dependency.Scope.Mode,
        _ body: (borrowing K.Value) -> R
    ) -> R where K.Value: ~Copyable & ~Escapable {
        switch mode {
        case .live: body(K.liveValue)
        case .preview: body(K.previewValue)
        case .test: body(K.testValue)
        }
    }

    @inlinable
    public subscript<K: Dependency.Key>(key: K.Type) -> K.Value
    where K.Value: Copyable & Escapable {
        get {
            value(for: key, mode: _mode ?? .live)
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
    public subscript<K: Dependency.Key.Test>(key: K.Type) -> K.Value
    where K.Value: Copyable & Escapable {
        get {
            value(for: key, mode: _mode == .preview ? .preview : .test)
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

    public mutating func set<K: Dependency.Key>(_ key: K.Type, _ value: consuming K.Value)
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
    public func merging(_ other: Dependency.Values) -> Dependency.Values {
        var result = Dependency.Values()

        result._preparedRef = other._preparedRef ?? self._preparedRef
        result._mode = other._mode ?? self._mode

        result._storage.copyFrom(_storage)

        result._storage.copyFrom(other._storage)
        return result
    }
}

extension Dependency.Values {

    /// The mode these values resolve keys in when no scope sets one.
    public var mode: Dependency.Scope.Mode? {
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
