import Foundation

// MARK: - AffinityCalculator
// 好感度经验/等级纯逻辑(tasks.md 1.5 强制单测 / T2.3)。
//   等级由 levelThresholds 决定:累计 exp >= thresholds[i] 即达到 i+1 级。
//   连续大量喂食可一次跨多级。等级只增不减。

public struct AffinityState: Sendable, Equatable {
    public var exp: Int
    public var level: Int
    public var dailyPetExp: Int   // 当日已通过抚摸获得的经验(用于封顶)

    public init(exp: Int = 0, level: Int = 1, dailyPetExp: Int = 0) {
        self.exp = exp
        self.level = level
        self.dailyPetExp = dailyPetExp
    }
}

public enum AffinitySource: Sendable, Equatable {
    case feed(ItemType)
    case pet
    case toyPlay
    case reunion
}

public enum AffinityCalculator {

    /// 由累计经验解算等级。levelThresholds 升序,thresholds[0] 通常为 0(=1 级门槛)。
    public static func level(forExp exp: Int, thresholds: [Int]) -> Int {
        guard !thresholds.isEmpty else { return 1 }
        var lvl = 1
        for (i, t) in thresholds.enumerated() where exp >= t {
            lvl = i + 1
        }
        return lvl
    }

    /// 计算某来源本次实际加成的经验(已考虑抚摸日封顶)。
    public static func expGain(
        for source: AffinitySource,
        state: AffinityState,
        config: AffinityConfig
    ) -> Int {
        switch source {
        case .feed(let item):
            return config.expPerFeed[item.rawValue] ?? 0
        case .pet:
            let remaining = max(0, config.dailyPetExpCap - state.dailyPetExp)
            return min(config.expPerPet, remaining)
        case .toyPlay:
            return config.expPerToyPlay
        case .reunion:
            return config.expPerReunion
        }
    }

    /// 应用一次好感事件,返回新状态与是否升级(可跨多级)。
    public static func apply(
        source: AffinitySource,
        to state: AffinityState,
        config: AffinityConfig
    ) -> (state: AffinityState, gained: Int, leveledUp: Bool, newLevels: [Int]) {
        let gain = expGain(for: source, state: state, config: config)
        var s = state
        s.exp += gain
        if case .pet = source {
            s.dailyPetExp += gain
        }
        let oldLevel = s.level
        let newLevel = level(forExp: s.exp, thresholds: config.levelThresholds)
        s.level = max(oldLevel, newLevel) // 只增不减
        let leveled = s.level > oldLevel
        let crossed = leveled ? Array((oldLevel + 1)...s.level) : []
        return (s, gain, leveled, crossed)
    }
}
