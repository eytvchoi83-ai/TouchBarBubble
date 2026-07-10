// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "TouchBarBubble",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(
            name: "TouchBarBubble", path: "Sources",
            linkerSettings: [.linkedFramework("IOKit")]
        )
    ]
)
