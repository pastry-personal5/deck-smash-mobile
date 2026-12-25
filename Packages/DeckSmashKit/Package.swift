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
    targets: [
        .target(name: "Domain"),
        .target(name: "Application", dependencies: ["Domain"]),
        .target(name: "Infrastructure", dependencies: ["Application", "Domain"]),
        .testTarget(name: "DomainTests", dependencies: ["Domain"]),
        .testTarget(name: "ApplicationTests", dependencies: ["Application", "Infrastructure"]),
        .testTarget(name: "InfrastructureTests", dependencies: ["Infrastructure"]),
    ]
)
