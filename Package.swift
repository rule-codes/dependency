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
        .library(name: "Dependency", targets: ["Dependency"])
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/witness", branch: "main"),
        .package(url: "https://github.com/rule-codes/ownership", branch: "main"),
    ],
    targets: [
        .target(
            name: "Dependency",
            dependencies: [
                .product(name: "Witness", package: "witness"),
                .product(name: "Ownership", package: "ownership"),
            ],
            path: "Sources/Dependency"
        ),
        .testTarget(
            name: "Dependency Tests",
            dependencies: [
                .target(name: "Dependency"),
                .product(name: "Witness", package: "witness"),
            ],
            path: "Tests/Dependency Tests"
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
