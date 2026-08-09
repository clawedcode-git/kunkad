// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "KunKad",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "KunKad", targets: ["KunKad"])
    ],
    dependencies: [],
    targets: [
        .executableTarget(
            name: "KunKad",
            dependencies: [],
            path: "Sources/KunKad",
            resources: [
                .process("WebResources")
            ]
        )
    ]
)
