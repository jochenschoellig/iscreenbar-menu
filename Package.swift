// swift-tools-version: 6.2
import PackageDescription

// The libraries of iScreenBar Menu, their tests and the demo. The app itself is the target
// "iScreenBar" in iScreenBar.xcodeproj, which uses these libraries as a local package.

let package = Package(
    name: "iScreenBarMenu",
    defaultLocalization: "en",
    platforms: [.macOS(.v26)],
    products: [
        .library(name: "iScreenBarKit", targets: ["iScreenBarKit"]),
        .library(name: "StudioDisplaySupport", targets: ["StudioDisplaySupport"]),
        .library(name: "LampControl", targets: ["LampControl"]),
        .library(name: "CameraSupport", targets: ["CameraSupport"]),
        .library(name: "ControlSupport", targets: ["ControlSupport"]),
        .library(name: "LampMenuUI", targets: ["LampMenuUI"])
    ],
    targets: [
        .target(name: "iScreenBarKit"),
        .target(name: "StudioDisplaySupport", dependencies: ["iScreenBarKit"]),
        .target(name: "LampControl", dependencies: ["iScreenBarKit"]),
        .target(name: "CameraSupport", dependencies: ["LampControl"]),
        .target(name: "ControlSupport"),
        .target(name: "LampMenuUI", dependencies: ["iScreenBarKit", "LampControl"], resources: [.process("Resources")]),
        .executableTarget(name: "iScreenBarDemo", dependencies: ["iScreenBarKit", "LampControl", "LampMenuUI"]),
        .testTarget(name: "iScreenBarKitTests", dependencies: ["iScreenBarKit"]),
        .testTarget(name: "StudioDisplaySupportTests", dependencies: ["StudioDisplaySupport"]),
        .testTarget(name: "LampControlTests", dependencies: ["LampControl"]),
        .testTarget(name: "CameraSupportTests", dependencies: ["CameraSupport"]),
        .testTarget(name: "ControlSupportTests", dependencies: ["ControlSupport", "LampMenuUI"]),
        .testTarget(name: "LampMenuUITests", dependencies: ["LampMenuUI"])
    ]
)
