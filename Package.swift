// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "DemoTyper",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(
            name: "DemoTyper",
            path: "Sources/DemoTyper",
            swiftSettings: [.swiftLanguageMode(.v5)]
        )
    ]
)
