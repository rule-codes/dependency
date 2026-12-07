
@inlinable
// swift-linter:disable:next compound identifier
// REASON: swift-dependencies' name for this entry point; this package mirrors that API.
public func withEscapedDependencies<R, E: Swift.Error>(
    _ operation: (__Dependency.Scope.Escaped) throws(E) -> R
) throws(E) -> R {
    try __Dependency.Scope.escape(operation)
}

@inlinable
// swift-linter:disable:next compound identifier
// REASON: swift-dependencies' name for this entry point; this package mirrors that API.
public func withEscapedDependencies<R, E: Swift.Error>(
    _ operation: (__Dependency.Scope.Escaped) async throws(E) -> R
) async throws(E) -> R {
    try await __Dependency.Scope.escape(operation)
}
