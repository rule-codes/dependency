internal import _Concurrency

extension TaskLocal {

    @inline(always)
    internal func bind<T>(_ value: Value, _ operation: () -> T) -> T {
        withValue(value, operation: operation)
    }
}
