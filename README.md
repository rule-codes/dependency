# dependency

Use this package when code reads a value by key from whatever is bound in the current task, with a live, a preview and a test value per key and overrides for one operation. Declare a dependency with `Dependency.Key` (a `liveValue`, and optionally `previewValue` and `testValue`), or with `Dependency.Key.Test` when it has no live value. Hold bindings in `Dependency.Values` and bind them, with a mode, for an operation with `Dependency.Scope.with(mode:_:operation:)`. Read with `Dependency.Scope[Key.self]`. `Dependency.Preparation` binds values once for a whole task tree. A dependency described as a struct of closures is generated with `@Interface` from the sibling package interface. When you need a property wrapper, use the swift-dependencies package.

## Laws

- A scope is in live mode unless `Dependency.Scope.with(mode:_:operation:)` sets a mode (`.live`, `.preview` or `.test`), or its modification sets the mode of the values. `Dependency.Scope.mode` is the current mode. A nested scope that sets no mode keeps the outer one.
- Without an override, a `Dependency.Key` resolves to `liveValue`, `previewValue` or `testValue` by mode. For a copyable value, `previewValue` defaults to `liveValue` and `testValue` defaults to `previewValue`. A key that only conforms to `Dependency.Key.Test` has `previewValue` default to `testValue`.
- A key that only conforms to `Dependency.Key.Test`, resolved in live mode with no override, traps in a debug build. In a release build it serves `testValue` and prints a warning to standard output once per key.
- Reading a key from `Dependency.Values` returns the value stored for that key if there is one, then the prepared value, then the default of the values' mode (live when none is set). Defaults are never stored, so they are evaluated again on every read.
- Keys are identified by their type, not their value type: two keys with the same value type keep separate values.
- `Dependency.Values` has value semantics. A copy keeps its own stored values and mode. A stored class instance is shared by reference, not copied.
- `merging(_:)` is right-biased: a key stored in both takes the argument's value, a key stored only in the receiver keeps it, and the mode is the argument's when it has one.
- `Dependency.Scope.with` copies the current values, applies the modification to that copy before the operation starts, and binds the copy for the operation only. The enclosing binding is back in place when the operation returns or throws, and a thrown error reaches the caller unchanged.
- `Dependency.Scope.current` returns a copy that carries the scope's mode: mutating it does not change the active binding, and it stays valid after its scope ends.
- `Dependency.Scope.peek(_:_:)` with a value that is neither copyable nor escapable ignores overrides and always uses the mode's default.
- Outside any scope the current values are empty and in live mode. Nothing detects that code is running under a test framework.
- Bindings are task-local. Child tasks (`async let`, task groups) inherit the binding across suspension, concurrent scopes in sibling tasks stay isolated from one another, and a detached task starts from the empty live values.
- `Dependency.Scope.Escaped`, from `Dependency.Scope.escape(_:)`, carries both values and mode. `Dependency.Scope.Captured` carries only values, so its operation runs in whatever mode is current where it is called.
