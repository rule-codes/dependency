extension __Dependency.Values {

    @safe
    @usableFromInline
    // swift-linter:disable:next unchecked sendable without reason
    // REASON: `__Dependency.Values` is a value type over this class: it copies the storage before any write (`_ensureUnique`), so a shared instance is only read, and the raw pointers it holds own immutable boxes of `Sendable` values.
    final class _Storage: @unchecked Sendable {
        @usableFromInline
        var dict: [ObjectIdentifier: UnsafeRawPointer]

        @usableFromInline
        init() {
            unsafe self.dict = [:]
        }

        deinit {
            var iter = unsafe dict.values.makeIterator()
            while let ptr = unsafe iter.next() {
                unsafe Unmanaged<AnyObject>.fromOpaque(ptr).release()
            }
        }
    }
}

extension __Dependency.Values._Storage {
    @usableFromInline
    func set(_ ptr: UnsafeRawPointer, for key: ObjectIdentifier) {
        unsafe dict[key] = ptr
    }

    @usableFromInline
    func copyFrom(_ other: __Dependency.Values._Storage) {
        var iter = unsafe other.dict.makeIterator()
        while let (key, ptr) = unsafe iter.next() {
            if let oldPtr = unsafe dict[key] {
                unsafe Unmanaged<AnyObject>.fromOpaque(oldPtr).release()
            }
            _ = unsafe Unmanaged<AnyObject>.fromOpaque(ptr).retain()
            unsafe set(ptr, for: key)
        }
    }
}
