import Foundation

// MARK: - ItemLedger
// 纯内存道具账本。App 层 ItemService 用 SwiftData 落地 ItemStock/ItemTransaction,
// 但对账不变式在此定义并单测(tasks.md 1.5 / T2.1 对账)。
//   不变式:对每种道具,Σcredit − Σdebit == 当前库存,且库存永不为负。

public struct LedgerEntry: Sendable, Equatable {
    public let itemType: String
    public let delta: Int      // 正为获取,负为消耗
    public let reason: String
    public let sequence: Int    // 单调递增序号(代替时间戳,便于确定性测试)

    public init(itemType: String, delta: Int, reason: String, sequence: Int) {
        self.itemType = itemType
        self.delta = delta
        self.reason = reason
        self.sequence = sequence
    }
}

public enum LedgerError: Error, Equatable {
    case insufficientBalance(itemType: String, have: Int, want: Int)
    case nonPositiveQuantity
}

public struct ItemLedger: Sendable {
    private(set) public var balances: [String: Int] = [:]
    private(set) public var transactions: [LedgerEntry] = []
    private var seq = 0

    public init() {}

    public func balance(of itemType: String) -> Int {
        balances[itemType] ?? 0
    }

    /// 获取道具。qty 必须 > 0。
    @discardableResult
    public mutating func credit(_ itemType: String, _ qty: Int, reason: String) throws -> LedgerEntry {
        guard qty > 0 else { throw LedgerError.nonPositiveQuantity }
        balances[itemType, default: 0] += qty
        let entry = LedgerEntry(itemType: itemType, delta: qty, reason: reason, sequence: nextSeq())
        transactions.append(entry)
        return entry
    }

    /// 消耗道具。余额不足抛错且库存不变(不出现负数)。
    @discardableResult
    public mutating func debit(_ itemType: String, _ qty: Int, reason: String) throws -> LedgerEntry {
        guard qty > 0 else { throw LedgerError.nonPositiveQuantity }
        let have = balance(of: itemType)
        guard have >= qty else {
            throw LedgerError.insufficientBalance(itemType: itemType, have: have, want: qty)
        }
        balances[itemType] = have - qty
        let entry = LedgerEntry(itemType: itemType, delta: -qty, reason: reason, sequence: nextSeq())
        transactions.append(entry)
        return entry
    }

    /// 对账:每种道具满足 Σdelta == 当前库存。
    public func reconciles() -> Bool {
        var summed: [String: Int] = [:]
        for t in transactions {
            summed[t.itemType, default: 0] += t.delta
        }
        // 库存中出现的所有 key 与流水求和后的 key 都要一致
        let keys = Set(summed.keys).union(balances.keys)
        for k in keys where (summed[k] ?? 0) != (balances[k] ?? 0) {
            return false
        }
        return true
    }

    private mutating func nextSeq() -> Int {
        seq += 1
        return seq
    }
}
