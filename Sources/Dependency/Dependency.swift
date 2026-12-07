
@propertyWrapper
public struct Dependency<Value: Sendable>: Sendable {
    /// Reads the value from the dependency values in scope.
    @usableFromInline
    internal let read: @Sendable (__DependencyValues) -> Value

    /// The values in scope where this dependency was created. A read lays the values in scope there over them, so
    /// an object built inside `withDependencies` keeps its overrides when it is used after the scope has ended.
    @usableFromInline
    internal let initial: __DependencyValues

    @usableFromInline
    internal let fileID: StaticString

    @usableFromInline
    internal let line: UInt

    /// Reads the dependency through a key path the caller holds. A key path literal takes the closure initializer.
    @_disfavoredOverload
    @inlinable
    public init(
        _ keyPath: some KeyPath<__DependencyValues, Value> & Sendable,
        fileID: StaticString = #fileID,
        line: UInt = #line
    ) {
        self.init({ $0[keyPath: keyPath] }, fileID: fileID, line: line)
    }

    @inlinable
    public init<Key: __Dependency.Key>(
        _ key: Key.Type,
        fileID: StaticString = #fileID,
        line: UInt = #line
    ) where Key.Value == Value {
        self.read = { $0[Key.self] }
        self.initial = __DependencyContext.current
        self.fileID = fileID
        self.line = line
    }

    /// Reads the dependency by a key that has a test value and may have no live value.
    @inlinable
    public init<Key: __Dependency.Key.Test>(
        _ key: Key.Type,
        fileID: StaticString = #fileID,
        line: UInt = #line
    ) where Key.Value == Value {
        self.read = { $0[Key.self] }
        self.initial = __DependencyContext.current
        self.fileID = fileID
        self.line = line
    }

    /// Reads the dependency through a closure. A key path literal, `@Dependency(\.value)`, converts to this closure.
    @inlinable
    public init(
        _ read: @escaping @Sendable (__DependencyValues) -> Value,
        fileID: StaticString = #fileID,
        line: UInt = #line
    ) {
        self.read = read
        self.initial = __DependencyContext.current
        self.fileID = fileID
        self.line = line
    }

    /// A property wrapper's `wrappedValue` has to be declared in its body.
    @inlinable
    public var wrappedValue: Value {
        read(initial.merging(__DependencyContext.current))
    }
}

extension Dependency where Value == Never {
    /// The protocol of a dependency key.
    public typealias Key = __Dependency.Key

    /// The dependency values, which a package extends with its key paths.
    public typealias Values = __Dependency.Values

    /// The namespace for generators of values (dates, identifiers) that a test controls.
    public typealias Generator = __DependencyGenerator

    /// A scope that escaped its closure and can be entered again later.
    public typealias Continuation = __Dependency.Scope.Escaped

    /// The scope of dependency values: `Dependency.Scope.with`, `Dependency.Scope.current`, `Dependency.Scope[Key.self]`.
    ///
    /// A static property, because the compiler infers `Value == Never` for a static member of this extension and
    /// not for a type alias used in an expression.
    public static var Scope: __Dependency.Scope.Type { __Dependency.Scope.self }

    /// The current context: its mode and the values in scope with the prepared values under them.
    public static var Context: __DependencyContext.Type { __DependencyContext.self }

    /// The preparation of values before the first read.
    public static var Preparation: __Dependency.Preparation.Type { __Dependency.Preparation.self }
}
