// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "DraglyKit",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "DraglyKit", targets: ["DraglyKit"]),
    ],
    targets: [
        .target(name: "DraglyKit"),
        .testTarget(name: "DraglyKitTests", dependencies: ["DraglyKit"]),
    ]
)
