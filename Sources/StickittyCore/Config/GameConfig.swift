import Foundation

// MARK: - GameConfig
// 对应 tasks.md 1.4 的数值配置。所有字段可选 + 提供默认值,
// 保证「配置项缺失时有默认值不崩溃」(验收 T1.1)。

public struct GameConfig: Codable, Sendable, Equatable {
    public var capture: CaptureConfig
    public var economy: EconomyConfig
    public var affinity: AffinityConfig
    public var minigame: MinigameConfig

    public init(
        capture: CaptureConfig = .default,
        economy: EconomyConfig = .default,
        affinity: AffinityConfig = .default,
        minigame: MinigameConfig = .default
    ) {
        self.capture = capture
        self.economy = economy
        self.affinity = affinity
        self.minigame = minigame
    }

    public static let `default` = GameConfig()

    // 缺字段容错解码
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        capture = try c.decodeIfPresent(CaptureConfig.self, forKey: .capture) ?? .default
        economy = try c.decodeIfPresent(EconomyConfig.self, forKey: .economy) ?? .default
        affinity = try c.decodeIfPresent(AffinityConfig.self, forKey: .affinity) ?? .default
        minigame = try c.decodeIfPresent(MinigameConfig.self, forKey: .minigame) ?? .default
    }
}

// MARK: - Capture

public struct CaptureConfig: Codable, Sendable, Equatable {
    public var maxThrowsPerEncounter: Int
    public var retryChancesPerPhoto: Int
    public var baseCatchRate: Double
    public var itemBonus: [String: Double]
    public var calmHitBonus: Double
    public var scaredPenalty: Double
    public var fleeThresholdScaredCount: Int
    /// T2.5 再相遇: 擦肩而过的猫同街区再遇捕获率加成
    public var missedRetryBonus: Double

    public init(
        maxThrowsPerEncounter: Int = 5,
        retryChancesPerPhoto: Int = 1,
        baseCatchRate: Double = 0.35,
        itemBonus: [String: Double] = ["food": 0.0, "sausage": 0.12, "can": 0.25],
        calmHitBonus: Double = 0.10,
        scaredPenalty: Double = 0.15,
        fleeThresholdScaredCount: Int = 2,
        missedRetryBonus: Double = 0.10
    ) {
        self.maxThrowsPerEncounter = maxThrowsPerEncounter
        self.retryChancesPerPhoto = retryChancesPerPhoto
        self.baseCatchRate = baseCatchRate
        self.itemBonus = itemBonus
        self.calmHitBonus = calmHitBonus
        self.scaredPenalty = scaredPenalty
        self.fleeThresholdScaredCount = fleeThresholdScaredCount
        self.missedRetryBonus = missedRetryBonus
    }

    public static let `default` = CaptureConfig()

    public init(from decoder: Decoder) throws {
        let d = CaptureConfig.default
        let c = try decoder.container(keyedBy: CodingKeys.self)
        maxThrowsPerEncounter = try c.decodeIfPresent(Int.self, forKey: .maxThrowsPerEncounter) ?? d.maxThrowsPerEncounter
        retryChancesPerPhoto = try c.decodeIfPresent(Int.self, forKey: .retryChancesPerPhoto) ?? d.retryChancesPerPhoto
        baseCatchRate = try c.decodeIfPresent(Double.self, forKey: .baseCatchRate) ?? d.baseCatchRate
        itemBonus = try c.decodeIfPresent([String: Double].self, forKey: .itemBonus) ?? d.itemBonus
        calmHitBonus = try c.decodeIfPresent(Double.self, forKey: .calmHitBonus) ?? d.calmHitBonus
        scaredPenalty = try c.decodeIfPresent(Double.self, forKey: .scaredPenalty) ?? d.scaredPenalty
        fleeThresholdScaredCount = try c.decodeIfPresent(Int.self, forKey: .fleeThresholdScaredCount) ?? d.fleeThresholdScaredCount
        missedRetryBonus = try c.decodeIfPresent(Double.self, forKey: .missedRetryBonus) ?? d.missedRetryBonus
    }
}

// MARK: - Economy

public struct EconomyConfig: Codable, Sendable, Equatable {
    public var dailyCheckinReward: [String: Int]
    public var stepsPerFood: Int
    public var dailyStepFoodCap: Int
    public var newUserGift: [String: Int]

    public init(
        dailyCheckinReward: [String: Int] = ["food": 3, "water": 1],
        stepsPerFood: Int = 1000,
        dailyStepFoodCap: Int = 5,
        newUserGift: [String: Int] = ["food": 10, "sausage": 3, "can": 1]
    ) {
        self.dailyCheckinReward = dailyCheckinReward
        self.stepsPerFood = stepsPerFood
        self.dailyStepFoodCap = dailyStepFoodCap
        self.newUserGift = newUserGift
    }

    public static let `default` = EconomyConfig()

    public init(from decoder: Decoder) throws {
        let d = EconomyConfig.default
        let c = try decoder.container(keyedBy: CodingKeys.self)
        dailyCheckinReward = try c.decodeIfPresent([String: Int].self, forKey: .dailyCheckinReward) ?? d.dailyCheckinReward
        stepsPerFood = try c.decodeIfPresent(Int.self, forKey: .stepsPerFood) ?? d.stepsPerFood
        dailyStepFoodCap = try c.decodeIfPresent(Int.self, forKey: .dailyStepFoodCap) ?? d.dailyStepFoodCap
        newUserGift = try c.decodeIfPresent([String: Int].self, forKey: .newUserGift) ?? d.newUserGift
    }
}

// MARK: - Affinity

public struct AffinityConfig: Codable, Sendable, Equatable {
    public var expPerFeed: [String: Int]
    public var expPerPet: Int
    public var dailyPetExpCap: Int
    public var expPerToyPlay: Int
    public var dailyToyPlays: Int
    public var levelThresholds: [Int]
    /// T2.5 再相遇经验
    public var expPerReunion: Int

    public init(
        expPerFeed: [String: Int] = ["food": 5, "sausage": 10, "can": 20],
        expPerPet: Int = 2,
        dailyPetExpCap: Int = 10,
        expPerToyPlay: Int = 8,
        dailyToyPlays: Int = 2,
        levelThresholds: [Int] = [0, 30, 80, 160, 280, 450],
        expPerReunion: Int = 15
    ) {
        self.expPerFeed = expPerFeed
        self.expPerPet = expPerPet
        self.dailyPetExpCap = dailyPetExpCap
        self.expPerToyPlay = expPerToyPlay
        self.dailyToyPlays = dailyToyPlays
        self.levelThresholds = levelThresholds
        self.expPerReunion = expPerReunion
    }

    public static let `default` = AffinityConfig()

    public init(from decoder: Decoder) throws {
        let d = AffinityConfig.default
        let c = try decoder.container(keyedBy: CodingKeys.self)
        expPerFeed = try c.decodeIfPresent([String: Int].self, forKey: .expPerFeed) ?? d.expPerFeed
        expPerPet = try c.decodeIfPresent(Int.self, forKey: .expPerPet) ?? d.expPerPet
        dailyPetExpCap = try c.decodeIfPresent(Int.self, forKey: .dailyPetExpCap) ?? d.dailyPetExpCap
        expPerToyPlay = try c.decodeIfPresent(Int.self, forKey: .expPerToyPlay) ?? d.expPerToyPlay
        dailyToyPlays = try c.decodeIfPresent(Int.self, forKey: .dailyToyPlays) ?? d.dailyToyPlays
        levelThresholds = try c.decodeIfPresent([Int].self, forKey: .levelThresholds) ?? d.levelThresholds
        expPerReunion = try c.decodeIfPresent(Int.self, forKey: .expPerReunion) ?? d.expPerReunion
    }
}

// MARK: - Minigame (喵喵小铺)

public struct MinigameConfig: Codable, Sendable, Equatable {
    public var mergeCafe: MergeCafeConfig

    public init(mergeCafe: MergeCafeConfig = .default) {
        self.mergeCafe = mergeCafe
    }

    public static let `default` = MinigameConfig()

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        mergeCafe = try c.decodeIfPresent(MergeCafeConfig.self, forKey: .mergeCafe) ?? .default
    }
}

public struct MergeCafeConfig: Codable, Sendable, Equatable {
    public var boardSize: Int
    public var energyCap: Int
    public var energyRegenMinutes: Int
    public var energyPerSpawn: Int
    public var activeOrderSlots: Int
    public var orderRewardTiers: [String: [String: Int]]
    public var dailyRewardCap: [String: Int]

    public init(
        boardSize: Int = 6,
        energyCap: Int = 50,
        energyRegenMinutes: Int = 10,
        energyPerSpawn: Int = 1,
        activeOrderSlots: Int = 3,
        orderRewardTiers: [String: [String: Int]] = [
            "low": ["food": 1],
            "mid": ["food": 2, "can": 0],
            "high": ["can": 1, "toy": 1]
        ],
        dailyRewardCap: [String: Int] = ["food": 6, "can": 1, "toy": 1]
    ) {
        self.boardSize = boardSize
        self.energyCap = energyCap
        self.energyRegenMinutes = energyRegenMinutes
        self.energyPerSpawn = energyPerSpawn
        self.activeOrderSlots = activeOrderSlots
        self.orderRewardTiers = orderRewardTiers
        self.dailyRewardCap = dailyRewardCap
    }

    public static let `default` = MergeCafeConfig()

    public init(from decoder: Decoder) throws {
        let d = MergeCafeConfig.default
        let c = try decoder.container(keyedBy: CodingKeys.self)
        boardSize = try c.decodeIfPresent(Int.self, forKey: .boardSize) ?? d.boardSize
        energyCap = try c.decodeIfPresent(Int.self, forKey: .energyCap) ?? d.energyCap
        energyRegenMinutes = try c.decodeIfPresent(Int.self, forKey: .energyRegenMinutes) ?? d.energyRegenMinutes
        energyPerSpawn = try c.decodeIfPresent(Int.self, forKey: .energyPerSpawn) ?? d.energyPerSpawn
        activeOrderSlots = try c.decodeIfPresent(Int.self, forKey: .activeOrderSlots) ?? d.activeOrderSlots
        orderRewardTiers = try c.decodeIfPresent([String: [String: Int]].self, forKey: .orderRewardTiers) ?? d.orderRewardTiers
        dailyRewardCap = try c.decodeIfPresent([String: Int].self, forKey: .dailyRewardCap) ?? d.dailyRewardCap
    }
}
