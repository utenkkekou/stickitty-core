import Foundation

// MARK: - 合成链配置表(T2.7 / T3.5 配置驱动)
// 新增一条链只改此表,不改合成/订单核心逻辑(验收 T3.5:核心 diff 为零)。

public struct MergeChain: Codable, Sendable, Equatable, Identifiable {
    public let id: String            // fish / meat / toy / dessert ...
    public let displayName: String
    public let levels: [MergeLevel]  // 5 级

    public init(id: String, displayName: String, levels: [MergeLevel]) {
        self.id = id
        self.displayName = displayName
        self.levels = levels
    }

    public var maxLevel: Int { levels.count }

    public func level(_ n: Int) -> MergeLevel? {
        guard n >= 1, n <= levels.count else { return nil }
        return levels[n - 1]
    }
}

public struct MergeLevel: Codable, Sendable, Equatable {
    public let name: String
    public let icon: String   // SF Symbol 名(占位;接入纸片剪贴素材后替换)

    public init(name: String, icon: String) {
        self.name = name
        self.icon = icon
    }
}

public enum MergeChainCatalog {
    /// MVP 锁定 3 条链(tasks.md T2.7:禁止本任务自行扩展内容量)。
    public static let mvp: [MergeChain] = [
        MergeChain(id: "fish", displayName: "鱼干链", levels: [
            MergeLevel(name: "小鱼干", icon: "fish"),
            MergeLevel(name: "鱼排", icon: "fish.fill"),
            MergeLevel(name: "鱼罐头", icon: "cylinder"),
            MergeLevel(name: "豪华鱼宴", icon: "cylinder.fill"),
            MergeLevel(name: "黄金鱼宴", icon: "crown")
        ]),
        MergeChain(id: "meat", displayName: "肉肉链", levels: [
            MergeLevel(name: "肉粒", icon: "circle"),
            MergeLevel(name: "小香肠", icon: "capsule"),
            MergeLevel(name: "鸡腿", icon: "fork.knife"),
            MergeLevel(name: "肉肉拼盘", icon: "takeoutbag.and.cup.and.straw"),
            MergeLevel(name: "至尊大肉宴", icon: "crown.fill")
        ]),
        MergeChain(id: "toy", displayName: "玩具链", levels: [
            MergeLevel(name: "毛线头", icon: "scribble"),
            MergeLevel(name: "毛线球", icon: "circle.circle"),
            MergeLevel(name: "逗猫棒", icon: "wand.and.stars"),
            MergeLevel(name: "玩具老鼠", icon: "hare"),
            MergeLevel(name: "豪华猫抓板", icon: "square.stack.3d.up")
        ])
    ]

    /// T3.5 备用甜点链(不在 MVP 启用,演示配置驱动)。
    public static let dessert = MergeChain(id: "dessert", displayName: "甜点链", levels: [
        MergeLevel(name: "猫薄荷饼干", icon: "leaf"),
        MergeLevel(name: "奶油泡芙", icon: "circle.hexagongrid"),
        MergeLevel(name: "猫爪蛋糕", icon: "birthday.cake"),
        MergeLevel(name: "水果塔", icon: "cup.and.saucer"),
        MergeLevel(name: "豪华猫布丁", icon: "crown.fill")
    ])
}
