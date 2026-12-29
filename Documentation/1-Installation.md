# Installation

Moxie is distributed with Swift Package Manager. It needs Swift 6.0 or later, and runs on Linux and on these platforms:

| Platform | Oldest version |
| :--- | :--- |
| macOS | 10.15 |
| iOS | 13 |
| tvOS | 13 |
| watchOS | 6 |

## Xcode

1. Go to File -> Add Package Dependencies...
2. Enter the repository URL: `https://github.com/DarthStrom/Moxie.git`
3. Select the version to use.
4. Add the Moxie library to your test target.

## Package.swift

Add Moxie to your package's dependencies, then to your test target:

```swift
dependencies: [
    .package(url: "https://github.com/DarthStrom/Moxie.git", from: "0.3.0"),
],
targets: [
    .testTarget(
        name: "MyAppTests",
        dependencies: [
            .product(name: "Moxie", package: "Moxie"),
        ]),
]
```
