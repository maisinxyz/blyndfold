// swift-tools-version: 5.9
import PackageDescription

// Tests the app's Logic/ folder, and the parts of Inputs/ that need no iPhone, on the Mac. Sources/ holds
// symlinks into "My App.swiftpm", because SwiftPM refuses target paths outside this folder.
let package = Package(
    name: "LogicTests",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "Logic", path: "Sources"),
        .testTarget(name: "LogicTests", dependencies: ["Logic"]),
    ]
)
