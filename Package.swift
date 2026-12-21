// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "iScreenBarMenu",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "iScreenBarKit", targets: ["iScreenBarKit"]),
        .library(name: "StudioDisplaySupport", targets: ["StudioDisplaySupport"])
    ],
    targets: [
        .target(name: "iScreenBarKit"),
        .target(name: "StudioDisplaySupport", dependencies: ["iScreenBarKit"]),
        .testTarget(name: "iScreenBarKitTests", dependencies: ["iScreenBarKit"]),
        .testTarget(name: "StudioDisplaySupportTests", dependencies: ["StudioDisplaySupport"])
    ]
)
