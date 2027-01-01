// swift-tools-version: 6.4

import PackageDescription

let package = Package(
    name: "dependency",
    platforms: [
        .macOS(.v27),
        .iOS(.v27),
        .tvOS(.v27),
        .watchOS(.v27),
        .visionOS(.v27),
    ],
    products: [
        .library(name: "Dependency", targets: ["Dependency"]),
        .library(name: "Dependency Test Support", targets: ["Dependency Test Support"]),
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/ownership", branch: "main"),
        .package(url: "https://github.com/rule-codes/standard-library-extensions", branch: "main"),
    ],
    targets: [
        .target(
            name: "Dependency",
            dependencies: [
                .product(name: "Ownership", package: "ownership")
            ],
            path: "Sources/Dependency"
        ),
        .target(
            name: "Dependency Test Support",
            dependencies: [
                .target(name: "Dependency")
            ],
            path: "Tests/Support"
        ),
        .testTarget(
            name: "Dependency Tests",
            dependencies: [
                .target(name: "Dependency"),
                .target(name: "Dependency Test Support"),
                .product(name: "Standard Library Extensions Test Support", package: "standard-library-extensions"),
            ],
            path: "Tests/Dependency Tests"
        ),
        .testTarget(
            name: "Dependency Conformance Tests",
            dependencies: [
                .target(name: "Dependency"),
                .target(name: "Dependency Test Support"),
                .product(name: "Standard Library Extensions Test Support", package: "standard-library-extensions"),
            ],
            path: "Tests/Dependency Conformance Tests"
        ),
    ],
    swiftLanguageModes: [.v6]
)

for target in package.targets where ![.system, .binary, .plugin, .macro].contains(target.type) {
    target.swiftSettings =
        (target.swiftSettings ?? []) + [
            .strictMemorySafety(),
            .enableUpcomingFeature("ExistentialAny"),
            .enableUpcomingFeature("InternalImportsByDefault"),
            .enableUpcomingFeature("MemberImportVisibility"),
            .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
            .enableUpcomingFeature("InferIsolatedConformances"),
            .enableExperimentalFeature("Lifetimes"),
            .treatAllWarnings(as: .error),
        ]
}
