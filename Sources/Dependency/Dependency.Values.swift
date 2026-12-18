public import Ownership

extension __Dependency {

    @frozen public struct Values: Sendable {

        @usableFromInline
        internal var _storage: _Storage

        @usableFromInline
        internal var _preparedRef: __Dependency.Preparation.Store?

        @usableFromInline
        internal var _mode: __Dependency.Scope.Mode?

        @usableFromInline
        internal var _chosen: Bool = false

        @usableFromInline
        internal var _root: __DependencyContext.Root?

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

        let root = _root ?? __DependencyContext.root
        if let prepared = root.prepared(K.self) {
            return prepared
        }

        return root.kept(K.self, mode: mode) {
            switch mode {
            case .live: K.liveValue
            case .preview: K.previewValue
            case .test: K.testValue
            }
        }.value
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

        let root = _root ?? __DependencyContext.root
        if let prepared = root.prepared(K.self) {
            return prepared
        }

        if mode == .live {
            __Dependency.Diagnostics.testDefaultServedInLive(K.self)
        }
        return root.kept(K.self, mode: mode) {
            mode == .preview ? K.previewValue : K.testValue
        }.value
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

        if let result = (_root ?? __DependencyContext.root).prepared(K.self, body) {
            return result
        }

        // TRACKING: rule-codes/toolchain-issues#28. A non-copyable default is evaluated on each read: Swift cannot yet
        // move the value of a static var requirement of a non-copyable type into a box, so the root cannot keep it.
        // WHEN TO REMOVE: when #28 is fixed, keep this default in the root as `kept` keeps a copyable one.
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
        var result: __Dependency.Values
        if unsafe other._storage.dict.isEmpty {
            result = self
        } else if unsafe _storage.dict.isEmpty {
            result = other
        } else {
            result = __Dependency.Values()
            result._storage.copyFrom(_storage)
            result._storage.copyFrom(other._storage)
        }

        result._preparedRef = other._preparedRef ?? self._preparedRef
        result._mode = other._mode ?? self._mode
        result._chosen = other._mode != nil ? other._chosen : self._chosen
        result._root = other._root ?? self._root
        return result
    }
}

extension __Dependency.Values {

    public var mode: __Dependency.Scope.Mode? {
        get { _mode }
        set {
            _mode = newValue
            _chosen = newValue != nil
        }
    }

    public var isTestContext: Bool {
        get { _mode == .test }
        set { mode = newValue ? .test : .live }
    }

    static let empty = Self()

    public static var test: Self {
        var values = Self.empty
        values.mode = .test
        return values
    }
}

extension __Dependency.Values {

    public func contains<K: __Dependency.Key.Test>(_ key: K.Type) -> Bool {
        unsafe _storage.dict[ObjectIdentifier(K.self)] != nil
    }
}
