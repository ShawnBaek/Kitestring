// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Kitestring",
    platforms: [.iOS(.v16), .macOS(.v13)],
    products: [
        // Motion for the screens you already have.
        .library(name: "Kitestring", targets: ["Kitestring"]),
        // Ready-made components, with everything in Kitestring.
        .library(name: "KitestringUI", targets: ["KitestringUI"]),
    ],
    targets: [
        .target(name: "Kitestring"),
        .target(name: "KitestringUI", dependencies: ["Kitestring"]),
        .testTarget(name: "KitestringTests", dependencies: ["Kitestring"]),
        .testTarget(name: "KitestringUITests", dependencies: ["KitestringUI"]),
    ]
)
