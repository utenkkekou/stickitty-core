import Foundation

// MARK: - ReunionMatcher(再相遇 · T2.5)
// 纯匹配逻辑:新猫的 colorProfile 与库中某猫一致且 geohash 相同 → 候选重逢。
// 关键约束(验收 T2.5):绝不自动合并;是否为同一只由用户在弹窗确认。

public struct ReunionCandidate: Sendable, Equatable {
    public let id: UUID
    public let colorProfile: String
    public let geohash: String?
    public let name: String

    public init(id: UUID, colorProfile: String, geohash: String?, name: String) {
        self.id = id
        self.colorProfile = colorProfile
        self.geohash = geohash
        self.name = name
    }
}

public enum ReunionMatcher {

    /// 在已知猫中寻找可能的重逢对象(同花色 + 同街区)。返回最近匹配的一只(由调用方保证顺序)。
    public static func match(
        newColorProfile: String,
        newGeohash: String?,
        among cats: [ReunionCandidate]
    ) -> ReunionCandidate? {
        guard let geo = newGeohash else { return nil }
        return cats.first { $0.colorProfile == newColorProfile && $0.geohash == geo }
    }
}
