#if canImport(Foundation)
    public import Dependency
    public import Foundation

    extension Calendar {
        @frozen public enum Key: Dependency.Key {
        }
    }

    extension Calendar.Key {
        public typealias Value = Calendar

        // swift-linter:disable:next compound identifier
        // REASON: `liveValue` is Dependency.Key's requirement; the lint misses the conformance inside `#if`.
        public static var liveValue: Calendar { .autoupdatingCurrent }
    }

    extension Dependency.Values {
        public var calendar: Calendar {
            get { self[Calendar.Key.self] }
            set { self[Calendar.Key.self] = newValue }
        }
    }
#endif
