// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "CmdPad",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(name: "CmdPad", path: "Sources/CmdPad"),
        .testTarget(name: "CmdPadTests", dependencies: ["CmdPad"], path: "Tests/CmdPadTests"),
    ]
)
