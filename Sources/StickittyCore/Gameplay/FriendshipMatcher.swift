import Foundation

// MARK: - FriendshipMatcher(两猫成为朋友 · T3.2)
// 纯逻辑:从家园的猫中挑一对「好朋友」(优先好感高的两只,排除已成为朋友的组合)。
// 触发时机(每日 ≤ 1)与合影贴纸生成在 App 层;此处只做可测的配对选择。

public struct FriendCandidate: Sendable, Equatable {
    public let id: UUID
    public let affinityLevel: Int
    public init(id: UUID, affinityLevel: Int) {
        self.id = id
        self.affinityLevel = affinityLevel
    }
}

public enum FriendshipMatcher {

    /// 顺序无关的组合键(用于持久化去重)。
    public static func pairKey(_ a: UUID, _ b: UUID) -> String {
        let s = [a.uuidString, b.uuidString].sorted()
        return s[0] + "|" + s[1]
    }

    /// 选一对可成为朋友的猫:按好感等级降序取最高的、尚未结为好友的一对。
    public static func pick(cats: [FriendCandidate], existingPairs: Set<String>) -> (UUID, UUID)? {
        guard cats.count >= 2 else { return nil }
        let sorted = cats.sorted { $0.affinityLevel > $1.affinityLevel }
        for i in 0..<sorted.count {
            for j in (i + 1)..<sorted.count {
                let key = pairKey(sorted[i].id, sorted[j].id)
                if !existingPairs.contains(key) {
                    return (sorted[i].id, sorted[j].id)
                }
            }
        }
        return nil  // 所有组合都已是朋友
    }
}
