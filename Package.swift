// swift-tools-version: 6.2
// The swift-tools-version declares the minimum version of Swift required to build this package.

// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "LumenKit",
    platforms: [.iOS(.v17)],
    products: [
        .library(name: "LumenKit", targets: ["LumenKit"])
    ],
    targets: [
        .target(name: "LumenKit")
    ]
)
