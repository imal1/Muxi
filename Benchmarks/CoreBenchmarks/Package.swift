// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "MuxiCoreBenchmarks",
    platforms: [
        .macOS(.v15),
    ],
    products: [
        .executable(name: "CoreBenchmarks", targets: ["CoreBenchmarks"])
    ],
    dependencies: [
        .package(path: "../../Packages/GhosttyVt"),
    ],
    targets: [
        .executableTarget(
            name: "CoreBenchmarks",
            dependencies: [
                .product(name: "GhosttyVt", package: "GhosttyVt"),
            ]
        )
    ]
)
