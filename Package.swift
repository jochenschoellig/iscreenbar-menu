// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "iScreenBarMenu",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "iScreenBarKit", targets: ["iScreenBarKit"])
    ],
    targets: [
        .target(name: "iScreenBarKit"),
        .testTarget(name: "iScreenBarKitTests", dependencies: ["iScreenBarKit"])
    ]
)
