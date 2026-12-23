// swift-tools-version: 5.9
import PackageDescription

// Tests the app's Logic/ folder on the Mac. Sources/Logic is a symlink to
// "My App.swiftpm/Logic", because SwiftPM refuses target paths outside this folder.
let package = Package(
    name: "LogicTests",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "Logic"),
        .testTarget(name: "LogicTests", dependencies: ["Logic"]),
    ]
)
