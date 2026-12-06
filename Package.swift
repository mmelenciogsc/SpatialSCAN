// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "SpatialSCAN",
    // The pure domain target is tested on macOS; App/ remains the iOS-only source boundary.
    platforms: [.iOS(.v17), .macOS(.v13)],
    products: [.library(name: "SpatialSCANCore", targets: ["SpatialSCANCore"])],
    dependencies: [.package(url: "https://github.com/meta/meta-wearables-dat-ios.git", revision: "2c772e03e6a2e74282ac6564c2424acf6e58d8f0")],
    targets: [.target(name: "SpatialSCANCore"), .testTarget(name: "SpatialSCANCoreTests", dependencies: ["SpatialSCANCore"])]
)
