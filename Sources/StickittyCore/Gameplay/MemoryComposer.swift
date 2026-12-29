import Foundation

// MARK: - MemoryComposer(记忆文案引擎 · T3.3)
// 纯函数:输入猫的统计数据,输出记忆文案。数据必须与真实记录 100% 一致(验收 T3.3)。
// 文案中的数字/道具名全部来自输入,不做任何编造。

public struct MemoryStats: Sendable, Equatable {
    public var name: String
    public var meetCount: Int
    public var daysKnown: Int
    public var stickerCount: Int
    public var affinityLevel: Int
    public var favoriteItem: String?   // 最常投喂/最近投喂的道具显示名
    public var petCount: Int

    public init(name: String, meetCount: Int, daysKnown: Int, stickerCount: Int,
                affinityLevel: Int, favoriteItem: String? = nil, petCount: Int = 0) {
        self.name = name
        self.meetCount = meetCount
        self.daysKnown = daysKnown
        self.stickerCount = stickerCount
        self.affinityLevel = affinityLevel
        self.favoriteItem = favoriteItem
        self.petCount = petCount
    }
}

public enum MemoryComposer {

    /// 生成所有当前数据支持的记忆文案(缺数据的条目自动跳过)。
    public static func lines(for s: MemoryStats) -> [String] {
        var out: [String] = []
        out.append("你们认识 \(s.daysKnown) 天啦")
        out.append("你已经遇见 \(s.name) \(s.meetCount) 次了")
        if let item = s.favoriteItem {
            out.append("它最喜欢你上次扔的\(item)")
        }
        if s.stickerCount > 0 {
            out.append("你已经收集了 \(s.name) 的 \(s.stickerCount) 张贴纸")
        }
        if s.petCount > 0 {
            out.append("你摸过 \(s.name) \(s.petCount) 次")
        }
        out.append("你和 \(s.name) 的好感到了 Lv.\(s.affinityLevel)")
        return out
    }

    /// 从候选中确定性地挑一条(便于在详情页顶部随机但可复现地展示)。
    public static func pick(for s: MemoryStats, seed: UInt64) -> String {
        let all = lines(for: s)
        guard !all.isEmpty else { return "你和 \(s.name) 的故事才刚刚开始" }
        var rng = SeededRandom(seed: seed == 0 ? 1 : seed)
        return all.randomElement(using: &rng) ?? all[0]
    }
}
