// swift-tools-version:6.0

import PackageDescription

let package = Package(
    name: "Moxie",
    // The oldest versions with task-local values, which `when` and `verify` rely on.
    platforms: [.macOS(.v10_15), .iOS(.v13), .tvOS(.v13), .watchOS(.v6)],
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
