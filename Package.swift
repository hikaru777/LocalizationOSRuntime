// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "LocalizationOSRuntime",
    platforms: [
        .iOS(.v16),
        .macOS(.v14),
    ],
    products: [
        .library(
            name: "LocalizationOSRuntime",
            targets: ["LocalizationOSRuntime"]
        ),
    ],
    targets: [
        .target(
            name: "LocalizationOSRuntime"
        ),
    ]
)
