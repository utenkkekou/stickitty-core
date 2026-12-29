import Foundation

// MARK: - SeededRandom
// 确定性随机源(SplitMix64)。用于捕获结算的可复现测试:
// 「固定随机种子验证概率区间」(tasks.md T1.5 / 验收 T1.5)。

public struct SeededRandom: RandomNumberGenerator, Sendable {
    private var state: UInt64

    public init(seed: UInt64) {
        // 避免 0 种子退化
        self.state = seed == 0 ? 0x9E3779B97F4A7C15 : seed
    }

    public mutating func next() -> UInt64 {
        state &+= 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }

    /// [0, 1) 均匀分布
    public mutating func nextUnit() -> Double {
        // 取高 53 位保证均匀
        let bits = next() >> 11
        return Double(bits) * (1.0 / 9007199254740992.0)
    }
}
