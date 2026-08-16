// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "GFRApp",
    platforms: [
        .iOS(.v17),
        .macOS(.v13),
    ],
    products: [
        .library(
            name: "GFRCore",
            targets: ["GFRCore"]
        ),
    ],
    targets: [
        .target(
            name: "GFRCore",
            path: "GFRApp/Domain"
        ),
        .testTarget(
            name: "GFRAppTests",
            dependencies: ["GFRCore"],
            path: "GFRAppTests"
        ),
    ]
)
