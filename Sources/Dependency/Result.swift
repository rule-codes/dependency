extension Result {

    @inline(always)
    internal init(running operation: () throws(Failure) -> Success) {
        do throws(Failure) {
            self = .success(try operation())
        } catch {
            self = .failure(error)
        }
    }

    @inline(always)
    internal func unwrapped() throws(Failure) -> Success {
        switch self {
        case .success(let value): return value
        case .failure(let error): throw error
        }
    }
}
