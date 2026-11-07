// swift-tools-version: 5.9

import PackageDescription

// The end-to-end bench for the terminal pipeline. The `Muxi` target is the app's
// own source — symlinked, never copied — for every layer that does not need
// UIKit: the parser and buffer, the grid the view draws, the engine, the input
// encoder, and the SSH transport. It carries the app's module name so the app's
// own unit tests for those layers build here unchanged (`MuxiUnitTests`). The
// harness drives real programs through it and compares what Muxi would show
// with what tmux shows for the same bytes. See docs/E2E-TESTING.md.
let package = Package(
    name: "MuxiE2E",
    platforms: [.macOS(.v14)],
    dependencies: [
        .package(url: "https://github.com/apple/swift-nio.git", from: "2.83.0"),
        .package(url: "https://github.com/apple/swift-nio-ssh.git", from: "0.9.0"),
        .package(url: "https://github.com/apple/swift-crypto.git", "3.0.0"..<"5.0.0"),
    ],
    targets: [
        .target(
            name: "Muxi",
            dependencies: [
                .product(name: "NIOCore", package: "swift-nio"),
                .product(name: "NIOPosix", package: "swift-nio"),
                .product(name: "NIOSSH", package: "swift-nio-ssh"),
                .product(name: "Crypto", package: "swift-crypto", condition: .when(platforms: [.linux])),
            ],
            swiftSettings: [.unsafeFlags(["-enable-testing"])]
        ),
        .target(
            name: "MuxiE2EKit",
            dependencies: ["Muxi"]
        ),
        .testTarget(
            name: "MuxiE2ETests",
            dependencies: ["Muxi", "MuxiE2EKit"]
        ),
        // The app's unit tests for the layers built here, symlinked from MuxiTests.
        .testTarget(
            name: "MuxiUnitTests",
            dependencies: ["Muxi"]
        ),
    ],
    swiftLanguageVersions: [.v5]
)
