import Foundation

// MARK: - EconomyCalc
// tasks.md T2.1 经济纯计算:步数兑换、签到奖励、新手礼包。所有数值来自 config。

public enum EconomyCalc {

    /// 步数兑换猫粮:按 stepsPerFood 兑换,单日封顶 dailyStepFoodCap。
    /// alreadyExchanged 为当日已兑换数量,返回本次「还能兑换」的数量。
    public static func foodFromSteps(
        steps: Int,
        alreadyExchangedToday: Int,
        config: EconomyConfig
    ) -> Int {
        guard config.stepsPerFood > 0 else { return 0 }
        let earnable = steps / config.stepsPerFood
        let remainingCap = max(0, config.dailyStepFoodCap - alreadyExchangedToday)
        return max(0, min(earnable, remainingCap))
    }

    /// 签到奖励(config 映射)。
    public static func checkinReward(config: EconomyConfig) -> [String: Int] {
        config.dailyCheckinReward
    }

    /// 新手礼包(config 映射)。
    public static func newUserGift(config: EconomyConfig) -> [String: Int] {
        config.newUserGift
    }

    /// 经济防架空校验(验收 T2.7):小铺每日封顶产出 < 签到+步数满额产出。
    /// 以「食物等价」粗略比较,供数值验算与测试使用。
    public static func minigameDoesNotOutpaceOuting(
        economy: EconomyConfig,
        mergeCafe: MergeCafeConfig
    ) -> Bool {
        let outingFood = (economy.dailyCheckinReward["food"] ?? 0) + economy.dailyStepFoodCap
        let cafeFood = mergeCafe.dailyRewardCap["food"] ?? 0
        return cafeFood < outingFood
    }
}
