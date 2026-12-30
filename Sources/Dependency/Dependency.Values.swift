public import Ownership

extension __Dependency {

    @frozen public struct Values {

        @usableFromInline
        internal var _stored: [ObjectIdentifier: __Dependency.Kept]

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
            self._stored = [:]
            self._preparedRef = nil
            self._mode = nil
        }

        @usableFromInline
        internal init(preparedStore: __Dependency.Preparation.Store?) {
            self._stored = [:]
            self._preparedRef = preparedStore
            self._mode = nil
        }
    }
}

extension __Dependency.Values {

    internal static func unboxed<K: __Dependency.Key.Test>(
        _ kept: __Dependency.Kept,
        _ key: K.Type
    ) -> Ownership.Immutable<K.Value> where K.Value: ~Copyable & Escapable {
        // SAFETY: every write of a table of boxes puts an `Ownership.Immutable<K.Value>` under the identifier of `K`.
        unsafe unsafeDowncast(__Dependency.object(kept), to: Ownership.Immutable<K.Value>.self)
    }

    @usableFromInline
    internal func box<K: __Dependency.Key.Test>(_ key: K.Type) -> Ownership.Immutable<K.Value>?
    where K.Value: ~Copyable & Escapable {
        guard let object = _stored[ObjectIdentifier(K.self)] else { return nil }
        return Self.unboxed(object, key)
    }

    @usableFromInline
    internal func stored<K: __Dependency.Key.Test>(_ key: K.Type) -> K.Value?
    where K.Value: Copyable & Escapable {
        box(key)?.value
    }

    @usableFromInline
    internal func provided<K: __Dependency.Key.Test>(_ key: K.Type) -> K.Value?
    where K.Value: Copyable & Escapable {
        stored(key)
            ?? (__Dependency.Preparation.store ?? _preparedRef)?.get(key)
            ?? (_root ?? __DependencyContext.root).prepared(key)
    }

    @usableFromInline
    internal func kept<K: __Dependency.Key.Test>(_ key: K.Type) -> K.Value?
    where K.Value: Copyable & Escapable {
        (_root ?? __DependencyContext.root).kept(key, mode: context)?.value
    }

    @usableFromInline
    internal func value<K: __Dependency.Key>(for key: K.Type, mode: __Dependency.Scope.Mode) -> K.Value
    where K.Value: Copyable & Escapable {
        if let provided = provided(key) {
            return provided
        }

        return (_root ?? __DependencyContext.root).kept(K.self, mode: mode) {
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
        if let provided = provided(key) {
            return provided
        }

        if mode == .live {
            __Dependency.Diagnostics.testDefaultServedInLive(K.self)
        }
        return (_root ?? __DependencyContext.root).kept(K.self, mode: mode) {
            mode == .preview ? K.previewValue : K.testValue
        }.value
    }

    @usableFromInline
    internal func withValue<K: __Dependency.Key, R>(
        for key: K.Type,
        mode: __Dependency.Scope.Mode,
        _ body: (borrowing K.Value) -> R
    ) -> R where K.Value: ~Copyable & Escapable {
        if let box = box(key) {
            return body(box.value)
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
            if let found = provided(key) ?? kept(key) { return found }
            return _scope { __Dependency.Scope[key] }
        }
        set {
            _stored[ObjectIdentifier(K.self)] = __Dependency.keeping(Ownership.Immutable(newValue))
        }
    }

    @inlinable
    public subscript<K: __Dependency.Key.Test>(key: K.Type) -> K.Value
    where K.Value: Copyable & Escapable {
        get {
            if let found = provided(key) ?? (context == .live ? nil : kept(key)) { return found }
            return _scope { __Dependency.Scope[key] }
        }
        set {
            _stored[ObjectIdentifier(K.self)] = __Dependency.keeping(Ownership.Immutable(newValue))
        }
    }

    public mutating func set<K: __Dependency.Key>(_ key: K.Type, _ value: consuming K.Value)
    where K.Value: ~Copyable & Escapable {
        _stored[ObjectIdentifier(K.self)] = __Dependency.keeping(Ownership.Immutable(value))
    }

    public func merging(_ other: __Dependency.Values) -> __Dependency.Values {
        var result = self
        if _stored.isEmpty {
            result._stored = other._stored
        } else {
            result._stored.merge(other._stored) { _, new in new }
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
        _stored[ObjectIdentifier(K.self)] != nil
    }
}
