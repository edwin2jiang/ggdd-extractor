// swift-tools-version:5.8
import PackageDescription

let package = Package(
    name: "GGDDExtractor",
    platforms: [.macOS(.v13)],
    products: [
        .executable(name: "GGDDExtractor", targets: ["GGDDExtractor"])
    ],
    targets: [
        .executableTarget(
            name: "GGDDExtractor",
            path: "Sources/GGDDExtractor"
        )
    ]
)
