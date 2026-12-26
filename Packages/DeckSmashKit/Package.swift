// swift-tools-version: 6.2
import PackageDescription

// Each layer may import only the layers listed in its dependencies.
let package = Package(
    name: "DeckSmashKit",
    // macOS is only for running the tests without a simulator.
    platforms: [.iOS("27.0"), .macOS("27.0")],
    products: [
        .library(name: "Domain", targets: ["Domain"]),
        .library(name: "Application", targets: ["Application"]),
        .library(name: "Infrastructure", targets: ["Infrastructure"]),
    ],
    // Exact versions, so that both devices always run the same code.
    dependencies: [
        .package(url: "https://github.com/groue/GRDB.swift", exact: "7.12.1"),
        .package(url: "https://github.com/meta/zstd", exact: "1.6.0"),
        .package(url: "https://github.com/weichsel/ZIPFoundation", exact: "0.9.21"),
        .package(url: "https://github.com/open-spaced-repetition/swift-fsrs", exact: "6.0.0"),
    ],
    targets: [
        .target(name: "Domain"),
        .target(name: "Application", dependencies: ["Domain"]),
        .target(
            name: "Infrastructure",
            dependencies: [
                "Application", "Domain", "ZIPFoundation",
                .product(name: "FSRS", package: "swift-fsrs"),
                .product(name: "GRDB", package: "GRDB.swift"),
                .product(name: "libzstd", package: "zstd"),
            ]
        ),
        .testTarget(name: "DomainTests", dependencies: ["Domain"]),
        .testTarget(
            name: "ApplicationTests",
            dependencies: [
                "Application", "Domain", "Infrastructure", "ZIPFoundation",
                .product(name: "GRDB", package: "GRDB.swift"),
            ]
        ),
        .testTarget(
            name: "InfrastructureTests",
            dependencies: [
                "Infrastructure", "Domain", "ZIPFoundation",
                .product(name: "GRDB", package: "GRDB.swift"),
                .product(name: "libzstd", package: "zstd"),
            ],
            resources: [.copy("Decks")]
        ),
    ]
)
