import Foundation

// MARK: - AnalyticsEvent
// 埋点事件枚举(tasks.md T1.1 + T2.2/T2.7 扩展)。App 层 AnalyticsService 消费。

public enum AnalyticsEvent: Equatable, Sendable {
    // Phase 1 核心链路
    case cameraOpened
    case catDetected(confidence: Double)
    case photoTaken
    case captureStarted
    case throwMade(item: ItemType, zone: LandingZone)
    case captureSucceeded
    case captureFailed
    case stickerRevealed
    case catPetted

    // Phase 2 经济与好感
    case itemGained(reason: String)
    case itemSpent(reason: String)
    case checkinDone
    case stepsExchanged(food: Int)

    // Phase 2 小游戏
    case minigameOpened
    case mergePerformed
    case orderCompleted(tier: String)
    case orderSwapped
    case minigameRewardCapped
    case toyUsed

    /// 事件名(下划线风格,与 tasks.md 列表一致)。
    public var name: String {
        switch self {
        case .cameraOpened:        return "camera_opened"
        case .catDetected:         return "cat_detected"
        case .photoTaken:          return "photo_taken"
        case .captureStarted:      return "capture_started"
        case .throwMade:           return "throw_made"
        case .captureSucceeded:    return "capture_succeeded"
        case .captureFailed:       return "capture_failed"
        case .stickerRevealed:     return "sticker_revealed"
        case .catPetted:           return "cat_petted"
        case .itemGained:          return "item_gained"
        case .itemSpent:           return "item_spent"
        case .checkinDone:         return "checkin_done"
        case .stepsExchanged:      return "steps_exchanged"
        case .minigameOpened:      return "minigame_opened"
        case .mergePerformed:      return "merge_performed"
        case .orderCompleted:      return "order_completed"
        case .orderSwapped:        return "order_swapped"
        case .minigameRewardCapped: return "minigame_reward_capped"
        case .toyUsed:             return "toy_used"
        }
    }

    /// 结构化参数。
    public var parameters: [String: String] {
        switch self {
        case .catDetected(let c):      return ["confidence": String(format: "%.2f", c)]
        case .throwMade(let item, let zone): return ["item": item.rawValue, "zone": zone.rawValue]
        case .itemGained(let r):       return ["reason": r]
        case .itemSpent(let r):        return ["reason": r]
        case .stepsExchanged(let f):   return ["food": String(f)]
        case .orderCompleted(let t):   return ["tier": t]
        default:                       return [:]
        }
    }
}

// MARK: - AnalyticsService 协议
// 实现见 App 层(控制台打印实现)。这里定义协议以便 Core 侧逻辑可注入埋点。

public protocol AnalyticsService: AnyObject, Sendable {
    func track(_ event: AnalyticsEvent)
}
