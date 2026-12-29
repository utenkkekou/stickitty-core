import Foundation

// MARK: - 领域枚举

/// 投掷落点三档判定(tasks.md T0.3 / T1.5):砸中 / 面前 / 偏远
public enum LandingZone: String, Codable, Sendable, CaseIterable {
    case hit    // 砸中猫头
    case front  // 落在猫面前
    case far    // 偏远
}

/// 猫行为状态机五状态(tasks.md T1.4)
public enum CatState: String, Codable, Sendable, CaseIterable {
    case idle
    case alert
    case scared
    case eating
    case calm
}

/// 道具类型。food/sausage/can 为 MVP 捕捉道具;water/toy 为 Phase 2。
public enum ItemType: String, Codable, Sendable, CaseIterable {
    case food
    case sausage
    case can
    case water
    case toy
}

public enum FleeReason: String, Codable, Sendable {
    case scaredOut       // scared 累计达阈值直接逃跑
    case throwsExhausted // 投掷次数用尽未成功
}

// MARK: - 结算状态与输入

/// 单场遭遇的可变结算状态(纯值语义,由调用方持有并回填)。
public struct EncounterState: Sendable, Equatable {
    public var throwsUsed: Int
    public var scaredCount: Int
    public var catState: CatState
    /// 擦肩而过的猫同街区再遇(T2.5),命中率 +missedRetryBonus
    public var isMissedRetry: Bool

    public init(
        throwsUsed: Int = 0,
        scaredCount: Int = 0,
        catState: CatState = .idle,
        isMissedRetry: Bool = false
    ) {
        self.throwsUsed = throwsUsed
        self.scaredCount = scaredCount
        self.catState = catState
        self.isMissedRetry = isMissedRetry
    }
}

public struct ThrowInput: Sendable, Equatable {
    public var item: ItemType
    public var zone: LandingZone

    public init(item: ItemType, zone: LandingZone) {
        self.item = item
        self.zone = zone
    }
}

/// 单次投掷结算结果。
public enum ThrowResult: Sendable, Equatable {
    case captured(catchChance: Double, rolled: Double)
    case fled(reason: FleeReason)
    /// 未成功也未逃跑,可继续投掷
    case continued(catchChance: Double, rolled: Double)
}

// MARK: - CaptureResolver
// 纯函数结算器(tasks.md T1.5 强制单测)。不含任何随机副作用之外的状态。

public enum CaptureResolver {

    /// 根据落点推导新状态与状态加成。
    /// - hit  → scared,-scaredPenalty
    /// - front→ calm(经 eating 过渡),+calmHitBonus
    /// - far  → alert,无加成
    public static func stateTransition(
        from _: CatState,
        zone: LandingZone,
        config: CaptureConfig
    ) -> (newState: CatState, bonus: Double) {
        switch zone {
        case .hit:   return (.scared, -config.scaredPenalty)
        case .front: return (.calm, config.calmHitBonus)
        case .far:   return (.alert, 0)
        }
    }

    /// 计算命中率 p = base + itemBonus + 状态加成 (+ missedRetryBonus),clamp 到 [0,1]。
    public static func catchChance(
        state: EncounterState,
        stateBonus: Double,
        item: ItemType,
        config: CaptureConfig
    ) -> Double {
        let itemBonus = config.itemBonus[item.rawValue] ?? 0
        let retry = state.isMissedRetry ? config.missedRetryBonus : 0
        let p = config.baseCatchRate + itemBonus + stateBonus + retry
        return min(max(p, 0), 1)
    }

    /// 结算一次投掷。返回新状态与结果。纯函数:随机源以 inout 传入以便复现。
    public static func resolveThrow<R: RandomNumberGenerator>(
        state: EncounterState,
        input: ThrowInput,
        config: CaptureConfig,
        rng: inout R
    ) -> (state: EncounterState, result: ThrowResult) {
        var s = state
        let transition = stateTransition(from: s.catState, zone: input.zone, config: config)
        s.catState = transition.newState
        if input.zone == .hit {
            s.scaredCount += 1
        }
        s.throwsUsed += 1

        // 惊吓累计达阈值 → 直接逃跑,不再判定捕获
        if s.scaredCount >= config.fleeThresholdScaredCount {
            return (s, .fled(reason: .scaredOut))
        }

        let chance = catchChance(state: s, stateBonus: transition.bonus, item: input.item, config: config)
        let roll = Double.random(in: 0..<1, using: &rng)

        if roll < chance {
            return (s, .captured(catchChance: chance, rolled: roll))
        }
        if s.throwsUsed >= config.maxThrowsPerEncounter {
            return (s, .fled(reason: .throwsExhausted))
        }
        return (s, .continued(catchChance: chance, rolled: roll))
    }
}

// MARK: - 首次捕捉引导

/// 在用户还没有收集任何猫时，将第一次投掷调整为保底成功。
/// 只改变本次遭遇使用的配置，不污染远程数值，也不会影响后续正常概率玩法。
public enum FirstCapturePolicy {
    public static func adjustedConfig(_ config: CaptureConfig, capturedCatCount: Int) -> CaptureConfig {
        guard capturedCatCount == 0 else { return config }
        var tutorial = config
        tutorial.baseCatchRate = 1
        tutorial.scaredPenalty = 0
        tutorial.fleeThresholdScaredCount = .max
        return tutorial
    }
}
