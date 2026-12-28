// swift-tools-version:6.0

import PackageDescription

let package = Package(
    name: "Moxie",
    products: [
        .library(
            name: "Moxie",
            targets: ["Moxie"]),
    ],
    targets: [
        .target(
            name: "Moxie"),
        .testTarget(
            name: "MoxieTests",
            dependencies: ["Moxie"]),
        // Compiles and runs the examples in README.md and Documentation/.
        .testTarget(
            name: "DocumentationTests",
            dependencies: ["Moxie"]),
    ]
)
