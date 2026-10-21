// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "DraglyKit",
    platforms: [.macOS(.v15)],
    products: [
        .library(name: "DraglyKit", targets: ["DraglyKit"]),
    ],
    targets: [
        .target(name: "DraglyKit", resources: [.process("Resources")]),
        .testTarget(name: "DraglyKitTests", dependencies: ["DraglyKit"]),
    ]
)
