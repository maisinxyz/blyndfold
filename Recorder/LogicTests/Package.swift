// swift-tools-version: 5.9
import PackageDescription

// Tests the recorder's Logic/ folder on the Mac. Sources/ holds a symlink, because SwiftPM refuses target paths outside this folder.
let package = Package(
    name: "LogicTests",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "Logic", path: "Sources"),
        .testTarget(name: "LogicTests", dependencies: ["Logic"]),
    ]
)
