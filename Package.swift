// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "SwiftHarmony",
    platforms: [
        .macOS(.v13),
        .iOS(.v16),
        .tvOS(.v16),
        .watchOS(.v9),
        .visionOS(.v1),
    ],
    products: [
        .library(
            name: "SwiftHarmony",
            targets: ["SwiftHarmony"])
    ],
    dependencies: [
        .package(url: "https://github.com/apple/swift-collections.git", .upToNextMinor(from: "1.2.0")),
        .package(url: "https://github.com/ordo-one/package-benchmark", .upToNextMajor(from: "1.29.4")),
        .package(url: "https://github.com/apple/swift-docc-plugin", from: "1.4.5"),
    ],
    targets: [
        .target(
            name: "SwiftHarmony",
            dependencies: [
                   .product(name: "Collections", package: "swift-collections")
                 ],
            resources: [
                .process("Resources")
            ]
        ),
        .testTarget(
            name: "SwiftHarmonyTests",
            dependencies: ["SwiftHarmony"],
            resources: [
                .copy("Resources"),
            ]
        )
    ]
)

// Benchmark of HarmonyBenchmarkTarget
package.targets += [
    .executableTarget(
        name: "HarmonyBenchmarkTarget",
        dependencies: [
            "SwiftHarmony",
            .product(name: "Benchmark", package: "package-benchmark"),
        ],
        path: "Benchmarks/HarmonyBenchmarkTarget",
        plugins: [
            .plugin(name: "BenchmarkPlugin", package: "package-benchmark")
        ]
    ),
]