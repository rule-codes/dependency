extension __Dependency {
    #if hasFeature(Embedded)
        @frozen @usableFromInline
        internal struct Kept: Sendable {

            @usableFromInline
            internal let object: @Sendable () -> AnyObject

            @inlinable
            internal init(object: @escaping @Sendable () -> AnyObject) {
                self.object = object
            }
        }
    #else
        @usableFromInline
        internal typealias Kept = any AnyObject & Sendable
    #endif
}

extension __Dependency {

    @inlinable
    internal static func keeping(_ object: some AnyObject & Sendable) -> Kept {
        #if hasFeature(Embedded)
            Kept(object: { object })
        #else
            object
        #endif
    }

    @inlinable
    internal static func object(_ kept: Kept) -> AnyObject {
        #if hasFeature(Embedded)
            kept.object()
        #else
            kept
        #endif
    }
}
