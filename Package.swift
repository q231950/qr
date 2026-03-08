// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "qr",
    platforms: [
        .macOS(.v26),
    ],
    products: [
        .executable(name: "qr", targets: ["qr"]),
        .library(name: "QRKit", targets: ["QRKit"]),
    ],
    dependencies: [
        .package(url: "https://github.com/apple/swift-argument-parser.git", from: "1.5.0"),
    ],
    targets: [
        .executableTarget(
            name: "qr",
            dependencies: [
                "QRKit",
                .product(name: "ArgumentParser", package: "swift-argument-parser"),
            ]
        ),
        .target(
            name: "QRKit"
        ),
        .testTarget(
            name: "QRKitTests",
            dependencies: ["QRKit"]
        ),
    ]
)
