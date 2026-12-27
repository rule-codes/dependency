# dependency

Use this package when your code reaches collaborators such as API clients, clocks, UUIDs or the current date from anywhere, without passing them through initializers, and you want to swap them in tests and previews.

Class: atom.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €1,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/dependency", branch: "main")`
- `.product(name: "Dependency", package: "dependency")`
- `.product(name: "Dependency Test Support", package: "dependency")`

Module `Tagged` here has the same name as the one of pointfreeco/swift-tagged; to use both, write:

`.product(name: "Tagged", package: "swift-tagged", moduleAliases: ["Tagged": "PointFreeTagged"])`

## Products

- `Dependency` (library)
- `Dependency Test Support` (library)

## Platforms

- macOS 27
- iOS 27
- tvOS 27
- watchOS 27
- visionOS 27

## Interface

### Dependency

- `Dependency` (struct)
- `Dependency.Escaped` (typealias)
- `Dependency.Generator` (typealias)
- `Dependency.Key` (typealias)
- `Dependency.Values` (typealias)

### Dependency_Test_Support

- `Dependency.Test` (enum)
- `Process Root Write` (enum)
