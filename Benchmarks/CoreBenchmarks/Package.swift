// swift-tools-version: 5.9

import PackageDescription

let package = Package(
    name: "MuxiCoreBenchmarks",
    products: [
        .executable(name: "CoreBenchmarks", targets: ["CoreBenchmarks"])
    ],
    targets: [
        .executableTarget(name: "CoreBenchmarks")
    ]
)
