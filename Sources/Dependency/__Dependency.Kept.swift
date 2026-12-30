extension __Dependency {

    // SAFETY: the object is `Sendable`, which `init` requires; it is held as `AnyObject` because Embedded Swift 6.4 cannot erase a generic class to `any AnyObject & Sendable`.
    @frozen @usableFromInline
    internal struct Kept: @unchecked Sendable {

        @usableFromInline
        internal let object: AnyObject

        @inlinable
        internal init(_ object: some AnyObject & Sendable) {
            self.object = object
        }
    }
}
