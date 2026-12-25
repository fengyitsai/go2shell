// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "Go2Shell",
    platforms: [.macOS(.v13)],
    products: [
        .executable(name: "Go2Shell", targets: ["Go2Shell"]),
    ],
    targets: [
        .target(name: "Go2ShellCore"),
        .executableTarget(name: "Go2Shell", dependencies: ["Go2ShellCore"]),
        .testTarget(name: "Go2ShellCoreTests", dependencies: ["Go2ShellCore"]),
    ]
)
