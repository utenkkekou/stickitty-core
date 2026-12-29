import Foundation

// MARK: - 喵喵小铺引擎(T2.7)
// 纯逻辑:棋盘 / 能量 / 合成 / 订单 / 产出封顶。可持久化(Codable),可离线补算。
// 表现层(SwiftUI 拖拽)只调用这些方法,不复制规则。

// MARK: 棋盘物品
public struct MergeCafeItem: Codable, Sendable, Equatable {
    public var chainId: String
    public var level: Int
    public init(chainId: String, level: Int) {
        self.chainId = chainId
        self.level = level
    }
}

public enum SpawnResult: Sendable, Equatable {
    case spawned(index: Int)
    case boardFull            // 「铺不下啦」
    case noEnergy
}

public enum MergeResult: Sendable, Equatable {
    case merged(newLevel: Int)
    case invalid              // 跨链/跨级/最高级/占格 → 物品回原位
}

// MARK: 棋盘
public struct MergeCafeBoard: Codable, Sendable, Equatable {
    public let size: Int
    public let generatorIndex: Int    // 灶台固定占格,不可合成/移动
    public var cells: [MergeCafeItem?]
    public var energy: Int
    public var lastEnergyTick: Date    // 能量上次结算时间(离线补算基准)

    public init(size: Int, generatorIndex: Int? = nil, energy: Int, now: Date) {
        self.size = size
        let gen = generatorIndex ?? (size * size / 2)   // 默认放中间
        self.generatorIndex = gen
        self.cells = Array(repeating: nil, count: size * size)
        self.energy = energy
        self.lastEnergyTick = now
    }

    public func isGenerator(_ index: Int) -> Bool { index == generatorIndex }

    public func item(at index: Int) -> MergeCafeItem? {
        guard cells.indices.contains(index) else { return nil }
        return cells[index]
    }

    private var firstEmptyCells: [Int] {
        cells.indices.filter { $0 != generatorIndex && cells[$0] == nil }
    }

    // MARK: 能量离线补算
    /// 按时间差补算能量(不超过 energyCap);系统时间回拨则不增长并把基准对齐到 now。
    public mutating func regenerateEnergy(now: Date, config: MergeCafeConfig) {
        guard config.energyRegenMinutes > 0 else { return }
        if now < lastEnergyTick {          // 回拨保护:不刷能量
            lastEnergyTick = now
            return
        }
        if energy >= config.energyCap {
            lastEnergyTick = now
            return
        }
        let elapsedMin = now.timeIntervalSince(lastEnergyTick) / 60.0
        let gained = Int(elapsedMin) / config.energyRegenMinutes
        guard gained > 0 else { return }
        let newEnergy = min(config.energyCap, energy + gained)
        let consumedMinutes = (newEnergy - energy) * config.energyRegenMinutes
        energy = newEnergy
        // 保留未满一个周期的余数
        lastEnergyTick = lastEnergyTick.addingTimeInterval(Double(consumedMinutes) * 60)
        if energy >= config.energyCap { lastEnergyTick = now }
    }

    // MARK: 灶台产出
    @discardableResult
    public mutating func spawn<R: RandomNumberGenerator>(
        chains: [MergeChain], config: MergeCafeConfig, rng: inout R
    ) -> SpawnResult {
        let empties = firstEmptyCells
        guard !empties.isEmpty else { return .boardFull }     // 满时不产出、不扣能量
        guard energy >= config.energyPerSpawn else { return .noEnergy }
        guard let chain = chains.randomElement(using: &rng) else { return .boardFull }
        let idx = empties.randomElement(using: &rng)!
        cells[idx] = MergeCafeItem(chainId: chain.id, level: 1)
        energy -= config.energyPerSpawn
        return .spawned(index: idx)
    }

    // MARK: 合成
    @discardableResult
    public mutating func merge(from: Int, to: Int, chains: [MergeChain]) -> MergeResult {
        guard from != to,
              !isGenerator(from), !isGenerator(to),
              let a = item(at: from), let b = item(at: to),
              a.chainId == b.chainId, a.level == b.level,
              let chain = chains.first(where: { $0.id == a.chainId }),
              a.level < chain.maxLevel
        else { return .invalid }

        cells[to] = MergeCafeItem(chainId: a.chainId, level: a.level + 1)
        cells[from] = nil
        return .merged(newLevel: a.level + 1)
    }

    /// 是否存在满足订单需求的物品。
    public func firstIndex(chainId: String, level: Int) -> Int? {
        cells.firstIndex { $0?.chainId == chainId && $0?.level == level }
    }
}

// MARK: - 订单
public struct MergeCafeOrder: Codable, Sendable, Equatable, Identifiable {
    public var id: String
    public var chainId: String
    public var level: Int
    public var tier: String            // low / mid / high
    public var customerCatId: UUID?    // 下单的猫(优先用户已收集的猫)
    public var bubble: String
    public var requiredCount: Int      // 需要交付的同款物品数量(普通=1,包场=2)
    public var isSpecial: Bool         // 包场特殊订单(T3.5)

    public init(id: String, chainId: String, level: Int, tier: String, customerCatId: UUID?, bubble: String,
                requiredCount: Int = 1, isSpecial: Bool = false) {
        self.id = id
        self.chainId = chainId
        self.level = level
        self.tier = tier
        self.customerCatId = customerCatId
        self.bubble = bubble
        self.requiredCount = requiredCount
        self.isSpecial = isSpecial
    }

    // 兼容旧持久化数据(缺 requiredCount/isSpecial 字段)
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        chainId = try c.decode(String.self, forKey: .chainId)
        level = try c.decode(Int.self, forKey: .level)
        tier = try c.decode(String.self, forKey: .tier)
        customerCatId = try c.decodeIfPresent(UUID.self, forKey: .customerCatId)
        bubble = try c.decode(String.self, forKey: .bubble)
        requiredCount = try c.decodeIfPresent(Int.self, forKey: .requiredCount) ?? 1
        isSpecial = try c.decodeIfPresent(Bool.self, forKey: .isSpecial) ?? false
    }
}

public struct OrderDelivery: Sendable, Equatable {
    public var itemsRewarded: [String: Int]   // 实际入账(已扣封顶)
    public var affinityExp: Int               // 给下单猫的好感经验
    public var capped: Bool                    // 是否触发封顶(物品被停发)
    public var customerCatId: UUID?
}

// MARK: - 每日产出封顶追踪
public struct DailyRewardTracker: Codable, Sendable, Equatable {
    public var granted: [String: Int]
    public var day: Date        // 记录归属自然日(startOfDay)
    public var orderSwaps: Int

    public init(granted: [String: Int] = [:], day: Date, orderSwaps: Int = 0) {
        self.granted = granted
        self.day = day
        self.orderSwaps = orderSwaps
    }

    /// 跨自然日则重置。
    public mutating func rolloverIfNeeded(now: Date, calendar: Calendar = .current) {
        if !calendar.isDate(now, inSameDayAs: day) {
            granted = [:]
            orderSwaps = 0
            day = calendar.startOfDay(for: now)
        }
    }
}

// MARK: - 订单结算器
public enum MergeCafeOrders {

    /// 由等级映射订单档位。
    public static func tier(forLevel level: Int) -> String {
        switch level {
        case ...2: return "low"
        case 3:    return "mid"
        default:   return "high"
        }
    }

    /// 下单猫好感经验:复用 config.affinity.expPerFeed,按档位映射。
    public static func affinityExp(tier: String, affinity: AffinityConfig) -> Int {
        switch tier {
        case "low":  return affinity.expPerFeed["food"] ?? 5
        case "mid":  return affinity.expPerFeed["sausage"] ?? 10
        default:     return affinity.expPerFeed["can"] ?? 20
        }
    }

    /// 包场特殊订单(T3.5):顾客为好感最高的猫,需交付 2 件同款物品。
    public static func makeSpecialOrder<R: RandomNumberGenerator>(
        customerCatId: UUID?, customerName: String, chains: [MergeChain], rng: inout R
    ) -> MergeCafeOrder {
        let chain = chains.randomElement(using: &rng) ?? chains[0]
        let level = 3   // 中级需求,但要两份
        let levelName = chain.level(level)?.name ?? "好吃的"
        return MergeCafeOrder(
            id: "special-" + UUID().uuidString, chainId: chain.id, level: level, tier: "high",
            customerCatId: customerCatId, bubble: "\(customerName)包场啦!想要两份\(levelName)",
            requiredCount: 2, isSpecial: true
        )
    }

    /// 交付订单:从棋盘移除 requiredCount 件匹配物品,按档位发奖(受封顶),给下单猫加好感。
    /// 返回 nil 表示棋盘匹配物品不足,交付失败(不改变任何状态)。
    public static func deliver(
        order: MergeCafeOrder,
        board: inout MergeCafeBoard,
        tracker: inout DailyRewardTracker,
        config: MergeCafeConfig,
        affinity: AffinityConfig,
        now: Date,
        calendar: Calendar = .current
    ) -> OrderDelivery? {
        // 先确认棋盘上有足够数量,再统一移除(避免部分移除导致状态不一致)
        let matching = board.cells.indices.filter {
            board.cells[$0]?.chainId == order.chainId && board.cells[$0]?.level == order.level
        }
        guard matching.count >= order.requiredCount else { return nil }
        for idx in matching.prefix(order.requiredCount) { board.cells[idx] = nil }
        tracker.rolloverIfNeeded(now: now, calendar: calendar)

        let tierReward = config.orderRewardTiers[order.tier] ?? [:]
        var actual: [String: Int] = [:]
        var cappedAny = false
        for (type, qty) in tierReward where qty > 0 {
            let cap = config.dailyRewardCap[type]
            let already = tracker.granted[type] ?? 0
            let allow: Int
            if let cap { allow = max(0, min(qty, cap - already)) } else { allow = qty }
            if allow < qty { cappedAny = true }
            if allow > 0 {
                actual[type] = allow
                tracker.granted[type, default: 0] += allow
            }
        }
        let exp = affinityExp(tier: order.tier, affinity: affinity)  // 好感照加,不受封顶影响
        return OrderDelivery(itemsRewarded: actual, affinityExp: exp, capped: cappedAny, customerCatId: order.customerCatId)
    }

    /// 「换一单」是否还有次数(每日 3 次)。
    public static func canSwap(tracker: DailyRewardTracker, dailyLimit: Int = 3, now: Date, calendar: Calendar = .current) -> Bool {
        var t = tracker
        t.rolloverIfNeeded(now: now, calendar: calendar)
        return t.orderSwaps < dailyLimit
    }
}
