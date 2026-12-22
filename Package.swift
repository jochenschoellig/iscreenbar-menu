// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "iScreenBarMenu",
    defaultLocalization: "en",
    platforms: [.macOS(.v26)],
    products: [
        .library(name: "iScreenBarKit", targets: ["iScreenBarKit"]),
        .library(name: "StudioDisplaySupport", targets: ["StudioDisplaySupport"]),
        .executable(name: "iScreenBarMenu", targets: ["iScreenBarMenu"])
    ],
    targets: [
        .target(name: "iScreenBarKit"),
        .target(name: "StudioDisplaySupport", dependencies: ["iScreenBarKit"]),
        .target(name: "LampControl", dependencies: ["iScreenBarKit"]),
        .target(name: "LampMenuUI", dependencies: ["iScreenBarKit", "LampControl"], resources: [.process("Resources")]),
        .executableTarget(name: "iScreenBarMenu",
                          dependencies: ["iScreenBarKit", "StudioDisplaySupport", "LampControl", "LampMenuUI"]),
        .executableTarget(name: "iScreenBarDemo", dependencies: ["iScreenBarKit", "LampControl", "LampMenuUI"]),
        .testTarget(name: "iScreenBarKitTests", dependencies: ["iScreenBarKit"]),
        .testTarget(name: "StudioDisplaySupportTests", dependencies: ["StudioDisplaySupport"]),
        .testTarget(name: "LampControlTests", dependencies: ["LampControl"]),
        .testTarget(name: "LampMenuUITests", dependencies: ["LampMenuUI"])
    ]
)
