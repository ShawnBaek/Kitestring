// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Kitestring",
    platforms: [.iOS(.v16), .macOS(.v13)],
    products: [
        .library(name: "Kitestring", targets: ["Kitestring"]),
    ],
    targets: [
        .target(name: "Kitestring"),
        .testTarget(name: "KitestringTests", dependencies: ["Kitestring"]),
    ]
)
