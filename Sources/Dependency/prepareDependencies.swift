internal import Synchronization

nonisolated(nonsending)
    // swift-linter:disable:next compound identifier
    // REASON: swift-dependencies' name for this entry point; this package mirrors that API.
    public func prepareDependencies<T, E: Swift.Error>(
        _ configure: (__Dependency.Preparation.Store) -> Void,
        operation: nonisolated(nonsending) () async throws(E) -> T
    ) async throws(E) -> T
{
    try await __Dependency.Preparation.with(configure, operation: operation)
}

// swift-linter:disable:next compound identifier
// REASON: swift-dependencies' name for this entry point; this package mirrors that API.
public func prepareDependencies<T, E: Swift.Error>(
    _ configure: (__Dependency.Preparation.Store) -> Void,
    operation: () throws(E) -> T
) throws(E) -> T {
    try __Dependency.Preparation.with(configure, operation: operation)
}

// swift-linter:disable:next compound identifier
// REASON: swift-dependencies' name for this entry point; this package mirrors that API.
public func prepareDependencies<R, E: Swift.Error>(
    _ update: (inout __Dependency.Values) throws(E) -> R
) throws(E) -> R {
    let root = __DependencyContext.root
    __Dependency.Diagnostics.writingRoot(root)
    var values = root.values.withLock { $0 } ?? __Dependency.Values.empty
    let result = try update(&values)
    root.values.replace { prepared in
        var other: __Dependency.Values? = (prepared ?? __Dependency.Values.empty).merging(values)
        swap(&prepared, &other)
        return other
    }
    return result
}
