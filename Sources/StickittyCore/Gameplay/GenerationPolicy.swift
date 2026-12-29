import Foundation

// MARK: - GenerationPolicy(贴纸生成任务重试策略 · T1.6)
// 纯逻辑:失败自动重试 2 次;彻底失败(累计尝试用尽)则将占位贴纸转正。
// 队列的持久化与生成调用在 App 层;此处只定义可测的状态转移与重试判定。

public enum GenerationTaskStatus: String, Codable, Sendable, CaseIterable {
    case pending      // 待生成
    case generating   // 生成中(展示「制作中」角标)
    case ready        // 完成(展示 NEW)
    case failed       // 彻底失败:占位贴纸转正,UI 无感知
}

public enum GenerationOutcome: Sendable, Equatable {
    case retry        // 还有重试机会
    case failedFinal  // 用尽,转正占位
}

public enum GenerationPolicy {
    /// 1 次初始 + 2 次重试 = 3 次总尝试。
    public static let maxAttempts = 3

    /// 某次尝试失败后如何处理。attempt 为「刚失败的这次」的序号(从 1 开始)。
    public static func afterFailure(attempt: Int, maxAttempts: Int = maxAttempts) -> GenerationOutcome {
        attempt >= maxAttempts ? .failedFinal : .retry
    }

    /// 是否还应继续尝试(用于队列循环判定)。
    public static func shouldAttempt(attemptCount: Int, maxAttempts: Int = maxAttempts) -> Bool {
        attemptCount < maxAttempts
    }

    /// 彻底失败时,占位贴纸对用户呈现为「可展示」(不显示错误)。
    /// 返回 UI 是否应把该贴纸当作可展示(ready 或 failed 均可展示)。
    public static func isDisplayable(_ status: GenerationTaskStatus) -> Bool {
        status == .ready || status == .failed
    }
}
