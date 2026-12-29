import Foundation

// MARK: - StopMotionLibrary(定格动画库 · T3.4)
// 配置表驱动:动作名 → 参数。新增动作只改此表,不改核心播放代码(验收 T3.4)。
// 参数描述纸片定格语言:阶梯帧数、6–8 FPS、位移/旋转幅度(表现层照此驱动)。

public struct StopMotionAction: Codable, Sendable, Equatable, Identifiable {
    public let id: String          // idle_breathe / sleep / stretch ...
    public let displayName: String
    public let frames: Int         // 关键帧数
    public let fps: Int            // 6–8
    public let bobbing: Double     // 纵向套位位移幅度(pt)
    public let rotation: Double    // 微旋转幅度(度)
    public let loops: Bool

    public init(id: String, displayName: String, frames: Int, fps: Int, bobbing: Double, rotation: Double, loops: Bool) {
        self.id = id
        self.displayName = displayName
        self.frames = frames
        self.fps = fps
        self.bobbing = bobbing
        self.rotation = rotation
        self.loops = loops
    }

    /// 每帧时长(秒),由 fps 推导。
    public var frameDuration: Double { fps > 0 ? 1.0 / Double(fps) : 0.14 }
}

public enum StopMotionLibrary {
    /// ≥ 10 个真实照片纸片定格动作。
    public static let all: [StopMotionAction] = [
        StopMotionAction(id: "idle_breathe", displayName: "呼吸",   frames: 3, fps: 7, bobbing: 2,  rotation: 0.5, loops: true),
        StopMotionAction(id: "tail_flick",   displayName: "摆尾",   frames: 4, fps: 8, bobbing: 1,  rotation: 1.0, loops: true),
        StopMotionAction(id: "sleep",        displayName: "打盹",   frames: 2, fps: 6, bobbing: 1,  rotation: 0.3, loops: true),
        StopMotionAction(id: "stretch",      displayName: "伸懒腰", frames: 4, fps: 7, bobbing: 3,  rotation: 1.5, loops: false),
        StopMotionAction(id: "knead",        displayName: "踩奶",   frames: 4, fps: 8, bobbing: 2,  rotation: 0.8, loops: true),
        StopMotionAction(id: "groom",        displayName: "理毛",   frames: 4, fps: 7, bobbing: 2,  rotation: 1.0, loops: true),
        StopMotionAction(id: "chase_tail",   displayName: "追尾巴", frames: 6, fps: 8, bobbing: 2,  rotation: 6.0, loops: false),
        StopMotionAction(id: "box_peek",     displayName: "盒中探头", frames: 3, fps: 6, bobbing: 3,  rotation: 1.0, loops: false),
        StopMotionAction(id: "startled",     displayName: "受惊",   frames: 3, fps: 8, bobbing: 4,  rotation: 2.0, loops: false),
        StopMotionAction(id: "beg_pet",      displayName: "求摸",   frames: 4, fps: 7, bobbing: 2,  rotation: 1.2, loops: false),
        StopMotionAction(id: "pounce",       displayName: "扑咬",   frames: 5, fps: 8, bobbing: 5,  rotation: 2.5, loops: false),
        StopMotionAction(id: "roll_belly",   displayName: "打滚露肚", frames: 4, fps: 7, bobbing: 3,  rotation: 8.0, loops: false)
    ]

    public static func action(_ id: String) -> StopMotionAction? {
        all.first { $0.id == id }
    }
}

// MARK: - 行为权重(受 personality 影响)
// tasks.md T3.1:家园自主行为的加权随机;性格影响权重。纯函数,便于测试。

public enum SanctuaryBehavior {
    public enum Kind: String, Sendable, CaseIterable {
        case wander    // 游走
        case nap       // 打盹
        case groom     // 理毛
        case play      // 玩闹(追蝴蝶/追尾)
        case begPet    // 求摸(高好感才触发)
    }

    public enum ToyResponse: String, Sendable, CaseIterable {
        case chase      // 主动追玩具
        case approach   // 靠近但不扑
        case watch      // 原地观察
        case retreat    // 胆怯后退
        case ignore     // 不感兴趣
    }

    public struct InteractionProfile: Sendable, Equatable {
        public let toyResponse: ToyResponse
        public let toySpeed: Double
        public let toyAttentionRadius: Double
        public let foodSpeed: Double
        public let foodInterest: Double

        public init(toyResponse: ToyResponse, toySpeed: Double, toyAttentionRadius: Double, foodSpeed: Double, foodInterest: Double) {
            self.toyResponse = toyResponse
            self.toySpeed = toySpeed
            self.toyAttentionRadius = toyAttentionRadius
            self.foodSpeed = foodSpeed
            self.foodInterest = foodInterest
        }
    }

    /// 按性格给出行为权重。权重仅相对大小有意义。
    public static func weights(personality: String, affinityLevel: Int) -> [Kind: Double] {
        var w: [Kind: Double] = [.wander: 1.0, .nap: 1.0, .groom: 0.8, .play: 0.8, .begPet: 0]
        switch personality {
        case "活泼", "好奇": w[.play] = 2.0; w[.wander] = 1.6
        case "慵懒", "高冷": w[.nap] = 2.2; w[.play] = 0.4
        case "黏人":       w[.wander] = 1.4
        case "胆小":       w[.nap] = 1.6; w[.play] = 0.5
        default: break
        }
        // 高好感(Lv4+)才会周期性求摸
        if affinityLevel >= 4 { w[.begPet] = 1.2 }
        return w
    }

    /// 确定性加权抽样(用于测试)。
    public static func pick<R: RandomNumberGenerator>(weights: [Kind: Double], using rng: inout R) -> Kind {
        let total = weights.values.reduce(0, +)
        guard total > 0 else { return .wander }
        var roll = Double.random(in: 0..<total, using: &rng)
        for kind in Kind.allCases {
            let w = weights[kind] ?? 0
            if roll < w { return kind }
            roll -= w
        }
        return .wander
    }

    /// 互动画像:家园道具交互使用。先用现有动作贴纸表达差异,需要更细动作时再补贴纸帧。
    public static func interactionProfile(personality: String, affinityLevel: Int) -> InteractionProfile {
        var profile = InteractionProfile(
            toyResponse: .approach,
            toySpeed: 180,
            toyAttentionRadius: 220,
            foodSpeed: 94,
            foodInterest: 1.0
        )

        switch personality {
        case "活泼", "好奇", "爱凑热闹":
            profile = InteractionProfile(toyResponse: .chase, toySpeed: 235, toyAttentionRadius: 280, foodSpeed: 100, foodInterest: 1.0)
        case "黏人", "超级亲人":
            profile = InteractionProfile(toyResponse: .approach, toySpeed: 200, toyAttentionRadius: 240, foodSpeed: 104, foodInterest: 1.1)
        case "高冷", "傲娇", "安静观察", "慢热绅士":
            profile = InteractionProfile(toyResponse: .watch, toySpeed: 120, toyAttentionRadius: 210, foodSpeed: 82, foodInterest: 0.8)
        case "胆小":
            profile = InteractionProfile(toyResponse: affinityLevel >= 3 ? .watch : .retreat, toySpeed: 190, toyAttentionRadius: 230, foodSpeed: 88, foodInterest: 0.9)
        case "机警":
            profile = InteractionProfile(toyResponse: affinityLevel >= 4 ? .chase : .watch, toySpeed: 215, toyAttentionRadius: 260, foodSpeed: 96, foodInterest: 1.0)
        case "慵懒", "呆萌":
            profile = InteractionProfile(toyResponse: .watch, toySpeed: 110, toyAttentionRadius: 190, foodSpeed: 72, foodInterest: 0.9)
        case "贪吃":
            profile = InteractionProfile(toyResponse: .ignore, toySpeed: 90, toyAttentionRadius: 150, foodSpeed: 118, foodInterest: 1.8)
        default:
            break
        }

        if affinityLevel >= 5, profile.toyResponse == .watch {
            profile = InteractionProfile(
                toyResponse: .approach,
                toySpeed: max(profile.toySpeed, 170),
                toyAttentionRadius: max(profile.toyAttentionRadius, 230),
                foodSpeed: profile.foodSpeed,
                foodInterest: profile.foodInterest
            )
        }

        return profile
    }
}
