import Foundation

// MARK: - 装饰系统(家园 T3.1 + 小铺 T3.5 共用)
// 成就解锁装饰;进入摆放模式拖动放置,位置持久化。
// 位置用归一化坐标(0..1),跨屏幕尺寸/横竖屏都稳定。核心逻辑纯粹可测。

/// 装饰所属场景。
public enum DecorationScene: String, Codable, Sendable, CaseIterable {
    case sanctuary   // 家园
    case cafe        // 喵喵小铺
}

/// 解锁条件。
public enum DecorationUnlockRule: Codable, Sendable, Equatable {
    case capturedCats(Int)          // 捕获猫达 N 只
    case totalOrders(Int)           // 小铺累计完成订单达 N 单
    case anyFullStickerSet          // 集齐任意一只猫的 6 张贴纸
}

public struct Decoration: Codable, Sendable, Equatable, Identifiable {
    public let id: String
    public let name: String
    public let icon: String          // SF Symbol 占位;接入纸片剪贴素材后替换
    public let scene: DecorationScene
    public let rule: DecorationUnlockRule

    public init(id: String, name: String, icon: String, scene: DecorationScene, rule: DecorationUnlockRule) {
        self.id = id
        self.name = name
        self.icon = icon
        self.scene = scene
        self.rule = rule
    }
}

public enum DecorationCatalog {
    public static let all: [Decoration] = [
        // 家园装饰(按捕获数解锁)
        Decoration(id: "cat_bed",    name: "猫窝",     icon: "bed.double.fill",   scene: .sanctuary, rule: .capturedCats(1)),
        Decoration(id: "scratcher",  name: "猫抓板",   icon: "square.stack.3d.up", scene: .sanctuary, rule: .capturedCats(3)),
        Decoration(id: "fish_flag",  name: "小鱼干旗", icon: "flag.fill",          scene: .sanctuary, rule: .capturedCats(5)),
        Decoration(id: "cat_tree",   name: "猫爬架",   icon: "tree.fill",          scene: .sanctuary, rule: .capturedCats(10)),
        Decoration(id: "champion",   name: "冠军奖杯", icon: "trophy.fill",        scene: .sanctuary, rule: .anyFullStickerSet),
        // 小铺装饰(按累计订单解锁)
        Decoration(id: "shop_sign",  name: "小铺招牌", icon: "signpost.right.fill", scene: .cafe, rule: .totalOrders(5)),
        Decoration(id: "vase",       name: "花瓶",     icon: "camera.macro",        scene: .cafe, rule: .totalOrders(15)),
        Decoration(id: "warm_curtain", name: "暖帘",   icon: "curtains.closed",     scene: .cafe, rule: .totalOrders(30))
    ]

    public static func scene(_ scene: DecorationScene) -> [Decoration] {
        all.filter { $0.scene == scene }
    }

    public static func decoration(_ id: String) -> Decoration? {
        all.first { $0.id == id }
    }
}

// MARK: - 解锁进度与判定
public struct DecorationProgress: Sendable, Equatable {
    public var capturedCats: Int
    public var totalOrders: Int
    public var hasAnyFullStickerSet: Bool

    public init(capturedCats: Int, totalOrders: Int, hasAnyFullStickerSet: Bool) {
        self.capturedCats = capturedCats
        self.totalOrders = totalOrders
        self.hasAnyFullStickerSet = hasAnyFullStickerSet
    }
}

public enum DecorationUnlock {
    public static func isUnlocked(_ d: Decoration, progress: DecorationProgress) -> Bool {
        switch d.rule {
        case .capturedCats(let n): return progress.capturedCats >= n
        case .totalOrders(let n):  return progress.totalOrders >= n
        case .anyFullStickerSet:   return progress.hasAnyFullStickerSet
        }
    }

    public static func unlocked(scene: DecorationScene, progress: DecorationProgress) -> [Decoration] {
        DecorationCatalog.scene(scene).filter { isUnlocked($0, progress: progress) }
    }
}

// MARK: - 已摆放装饰(归一化坐标持久化)
public struct PlacedDecoration: Codable, Sendable, Equatable, Identifiable {
    public let id: UUID
    public let decorationId: String
    public let scene: DecorationScene
    public var x: Double   // 0..1
    public var y: Double   // 0..1
    public var scale: Double
    public var rotation: Double

    public init(
        id: UUID = UUID(),
        decorationId: String,
        scene: DecorationScene,
        x: Double,
        y: Double,
        scale: Double = 1,
        rotation: Double = 0
    ) {
        self.id = id
        self.decorationId = decorationId
        self.scene = scene
        self.x = min(max(x, 0), 1)
        self.y = min(max(y, 0), 1)
        self.scale = min(max(scale, 0.65), 1.65)
        self.rotation = rotation
    }

    /// 夹紧到 [0,1],防止拖出屏幕后越界。
    public mutating func move(toX nx: Double, y ny: Double) {
        x = min(max(nx, 0), 1)
        y = min(max(ny, 0), 1)
    }

    public mutating func resize(to newScale: Double) {
        scale = min(max(newScale, 0.65), 1.65)
    }

    public mutating func rotate(by degrees: Double) {
        rotation = (rotation + degrees).truncatingRemainder(dividingBy: 360)
    }

    private enum CodingKeys: String, CodingKey {
        case id, decorationId, scene, x, y, scale, rotation
    }

    public init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            id: try values.decode(UUID.self, forKey: .id),
            decorationId: try values.decode(String.self, forKey: .decorationId),
            scene: try values.decode(DecorationScene.self, forKey: .scene),
            x: try values.decode(Double.self, forKey: .x),
            y: try values.decode(Double.self, forKey: .y),
            scale: try values.decodeIfPresent(Double.self, forKey: .scale) ?? 1,
            rotation: try values.decodeIfPresent(Double.self, forKey: .rotation) ?? 0
        )
    }

    public func encode(to encoder: Encoder) throws {
        var values = encoder.container(keyedBy: CodingKeys.self)
        try values.encode(id, forKey: .id)
        try values.encode(decorationId, forKey: .decorationId)
        try values.encode(scene, forKey: .scene)
        try values.encode(x, forKey: .x)
        try values.encode(y, forKey: .y)
        try values.encode(scale, forKey: .scale)
        try values.encode(rotation, forKey: .rotation)
    }
}
