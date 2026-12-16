// swift-tools-version: 6.2
import PackageDescription

// Runs model security regression tests without the iOS SDK or telemetry SDKs.
let package = Package(
    name: "WordGuessCore",
    platforms: [.macOS(.v13), .iOS(.v16)],
    products: [.library(name: "WordGuessCore", targets: ["WordGuessCore"])],
    targets: [
        .target(name: "WordGuessCore", path: "Models"),
        .testTarget(name: "WordGuessCoreTests", dependencies: ["WordGuessCore"], path: "Tests/WordGuessCoreTests")
    ]
)
