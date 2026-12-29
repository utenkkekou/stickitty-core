// swift-tools-version: 5.9
import PackageDescription

// StickittyCore — 平台无关的纯逻辑内核。
// 不依赖 SwiftUI / SwiftData / Vision，可在 macOS 上用 `swift test` 快速验证。
// 承载 tasks.md 1.5 中强制要求单元测试的四类逻辑:
//   捕获率结算 / 道具流水对账 / 好感度升级 / 日期跨天判定
let package = Package(
    name: "StickittyCore",
    platforms: [
        .iOS(.v17),
        .macOS(.v13)
    ],
    products: [
        .library(name: "StickittyCore", targets: ["StickittyCore"])
    ],
    targets: [
        .target(
            name: "StickittyCore",
            resources: [
                .process("Resources")
            ]
        ),
        .testTarget(
            name: "StickittyCoreTests",
            dependencies: ["StickittyCore"]
        )
    ]
)
