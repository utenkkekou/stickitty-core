import Foundation

// MARK: - DexTasks(图鉴任务 · T2.1)
// 静态任务表 + 完成判定。达成条件后发奖(走流水),不可重复领取(由上层记录已领取 id)。

public enum DexMetric: String, Codable, Sendable {
    case capturedCats   // 捕获猫总数
    case totalPets      // 累计抚摸次数
}

public struct DexTask: Codable, Sendable, Equatable, Identifiable {
    public let id: String
    public let title: String
    public let metric: DexMetric
    public let threshold: Int
    public let reward: [String: Int]

    public init(id: String, title: String, metric: DexMetric, threshold: Int, reward: [String: Int]) {
        self.id = id
        self.title = title
        self.metric = metric
        self.threshold = threshold
        self.reward = reward
    }
}

public enum DexTaskCatalog {
    public static let all: [DexTask] = [
        DexTask(id: "capture_1",  title: "遇见第一只猫",   metric: .capturedCats, threshold: 1,  reward: ["food": 5, "sausage": 2]),
        DexTask(id: "capture_5",  title: "收集 5 只猫",     metric: .capturedCats, threshold: 5,  reward: ["can": 1, "sausage": 3]),
        DexTask(id: "capture_10", title: "收集 10 只猫",    metric: .capturedCats, threshold: 10, reward: ["can": 2, "toy": 1]),
        DexTask(id: "capture_20", title: "收集 20 只猫",    metric: .capturedCats, threshold: 20, reward: ["can": 3, "toy": 2]),
        DexTask(id: "pet_10",     title: "累计抚摸 10 次",  metric: .totalPets,    threshold: 10, reward: ["food": 5]),
        DexTask(id: "pet_50",     title: "累计抚摸 50 次",  metric: .totalPets,    threshold: 50, reward: ["food": 10, "can": 1])
    ]

    /// 给定当前进度,返回已达成但未领取的任务。
    public static func claimable(
        capturedCats: Int,
        totalPets: Int,
        claimedIds: Set<String>
    ) -> [DexTask] {
        all.filter { task in
            guard !claimedIds.contains(task.id) else { return false }
            switch task.metric {
            case .capturedCats: return capturedCats >= task.threshold
            case .totalPets:    return totalPets >= task.threshold
            }
        }
    }

    public static func progress(_ task: DexTask, capturedCats: Int, totalPets: Int) -> Int {
        switch task.metric {
        case .capturedCats: return min(capturedCats, task.threshold)
        case .totalPets:    return min(totalPets, task.threshold)
        }
    }
}
