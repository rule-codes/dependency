@propertyWrapper
@frozen public struct Dependency<Value>: Sendable {
    @usableFromInline
    internal let read: @Sendable (__DependencyValues) -> Value

    @usableFromInline
    internal let initial: __DependencyValues

    @usableFromInline
    internal let fileID: StaticString

    @usableFromInline
    internal let line: UInt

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

    @inlinable
    public var wrappedValue: Value {
        read(initial.merging(__DependencyContext.current))
    }
}

extension Dependency where Value == Never {
    public typealias Key = __Dependency.Key

    public typealias Values = __Dependency.Values

    public typealias Generator = __DependencyGenerator

    public typealias Continuation = __Dependency.Scope.Escaped

    public static var Scope: __Dependency.Scope.Type { __Dependency.Scope.self }

    public static var Context: __DependencyContext.Type { __DependencyContext.self }

    public static var Preparation: __Dependency.Preparation.Type { __Dependency.Preparation.self }
}
