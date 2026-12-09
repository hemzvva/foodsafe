// swift-tools-version: 6.0
import PackageDescription

/// The FoodSafe code in the layers of `03-ENGINEERING/ARCHITECTURE.md` §2.
/// Every target compiles in the Swift 6 language mode; a layer imports only
/// itself and the layers to its left.
let package = Package(
    name: "FoodSafeKit",
    defaultLocalization: "en",
    platforms: [
        .iOS("26.1"),
        .macOS(.v14)
    ],
    products: [
        .library(name: "FoodSafeCore", targets: ["FoodSafeCore"]),
        .library(name: "FoodSafeData", targets: ["FoodSafeData"]),
        .library(name: "FoodSafeServices", targets: ["FoodSafeServices"]),
        .library(name: "FoodSafeFeatures", targets: ["FoodSafeFeatures"]),
        .library(name: "FoodSafeFakes", targets: ["FoodSafeFakes"])
    ],
    targets: [
        .target(name: "FoodSafeCore"),
        .target(name: "FoodSafeData", dependencies: ["FoodSafeCore"]),
        .target(name: "FoodSafeServices", dependencies: ["FoodSafeCore", "FoodSafeData"]),
        .target(name: "FoodSafeFeatures", dependencies: ["FoodSafeCore", "FoodSafeData", "FoodSafeServices"]),
        .target(name: "FoodSafeFakes", dependencies: ["FoodSafeCore", "FoodSafeData", "FoodSafeServices"]),
        .testTarget(
            name: "FoodSafeCoreTests",
            dependencies: ["FoodSafeCore"],
            resources: [
                .copy("Fixtures/c1.json"),
                .copy("Fixtures/kitchens.json"),
                .copy("Fixtures/rules-vectors.json"),
                .copy("Fixtures/session-ss1.json")
            ]
        ),
        .testTarget(name: "FoodSafeDataTests", dependencies: ["FoodSafeCore", "FoodSafeData"]),
        .testTarget(name: "FoodSafeServicesTests", dependencies: ["FoodSafeCore", "FoodSafeData", "FoodSafeServices"]),
        .testTarget(
            name: "FoodSafeFeaturesTests",
            dependencies: ["FoodSafeCore", "FoodSafeData", "FoodSafeServices", "FoodSafeFeatures", "FoodSafeFakes"]
        )
    ],
    swiftLanguageModes: [.v6]
)
