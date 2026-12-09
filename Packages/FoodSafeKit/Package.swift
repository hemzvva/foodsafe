// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "FoodSafeKit",
    platforms: [
        .iOS("26.1"),
        .macOS("26.0"),
    ],
    products: [
        .library(name: "FoodSafeCore", targets: ["FoodSafeCore"]),
        .library(name: "FoodSafeData", targets: ["FoodSafeData"]),
        .library(name: "FoodSafeServices", targets: ["FoodSafeServices"]),
        .library(name: "FoodSafeFeatures", targets: ["FoodSafeFeatures"]),
        .library(name: "FoodSafeFakes", targets: ["FoodSafeFakes"]),
    ],
    targets: [
        .target(
            name: "FoodSafeCore",
            path: "Sources/FoodSafeCore"
        ),
        .target(
            name: "FoodSafeData",
            dependencies: ["FoodSafeCore"],
            path: "Sources/FoodSafeData"
        ),
        .target(
            name: "FoodSafeServices",
            dependencies: ["FoodSafeCore", "FoodSafeData"],
            path: "Sources/FoodSafeServices"
        ),
        .target(
            name: "FoodSafeFakes",
            dependencies: ["FoodSafeCore", "FoodSafeServices"],
            path: "Sources/FoodSafeFakes"
        ),
        .target(
            name: "FoodSafeFeatures",
            dependencies: ["FoodSafeCore", "FoodSafeData", "FoodSafeServices"],
            path: "Sources/FoodSafeFeatures"
        ),
        .testTarget(
            name: "FoodSafeCoreTests",
            dependencies: ["FoodSafeCore"],
            path: "Tests/FoodSafeCoreTests",
            resources: [.copy("Fixtures")]
        ),
        .testTarget(
            name: "FoodSafeDataTests",
            dependencies: ["FoodSafeCore", "FoodSafeData"],
            path: "Tests/FoodSafeDataTests"
        ),
        .testTarget(
            name: "FoodSafeServicesTests",
            dependencies: ["FoodSafeCore", "FoodSafeData", "FoodSafeServices", "FoodSafeFakes"],
            path: "Tests/FoodSafeServicesTests"
        ),
        .testTarget(
            name: "FoodSafeFeaturesTests",
            dependencies: ["FoodSafeCore", "FoodSafeData", "FoodSafeServices", "FoodSafeFakes", "FoodSafeFeatures"],
            path: "Tests/FoodSafeFeaturesTests"
        ),
    ],
    swiftLanguageModes: [.v6]
)
