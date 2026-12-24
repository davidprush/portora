// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "Portora",
    platforms: [.macOS(.v15)],
    products: [
        .library(name: "PortoraCore", targets: ["PortoraCore"]),
        .executable(name: "Portora", targets: ["PortoraApp"]),
    ],
    dependencies: [
        .package(url: "https://github.com/ml-explore/mlx-swift", .upToNextMinor(from: "0.33.0")),
        .package(url: "https://github.com/ml-explore/mlx-swift-lm", .upToNextMinor(from: "3.33.0")),
        .package(url: "https://github.com/huggingface/swift-transformers", from: "1.3.0"),
    ],
    targets: [
        // Every rule and all saved data. No windows, no clipboard, no model.
        .target(name: "PortoraCore"),
        // The optional on-device summary. Only this module knows about MLX.
        .target(name: "PortoraSummary", dependencies: [
            "PortoraCore",
            .product(name: "MLX", package: "mlx-swift"),
            .product(name: "MLXLLM", package: "mlx-swift-lm"),
            .product(name: "MLXLMCommon", package: "mlx-swift-lm"),
            .product(name: "Tokenizers", package: "swift-transformers"),
        ]),
        .target(name: "PortoraUI", dependencies: ["PortoraCore"]),
        .executableTarget(name: "PortoraApp", dependencies: ["PortoraCore", "PortoraUI", "PortoraSummary"]),
        .testTarget(name: "PortoraTests", dependencies: ["PortoraCore", "PortoraUI", "PortoraSummary"]),
    ]
)
