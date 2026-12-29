import XCTest
@testable import StickittyCore

final class MergeCafeTests: XCTestCase {

    let chains = MergeChainCatalog.mvp
    var cfg: MergeCafeConfig { .default }
    let epoch = Date(timeIntervalSince1970: 1_700_000_000)

    private func board(energy: Int = 50) -> MergeCafeBoard {
        MergeCafeBoard(size: 6, generatorIndex: 0, energy: energy, now: epoch)
    }

    // MARK: 合成规则
    func testMergeSameChainSameLevel() {
        var b = board()
        b.cells[1] = MergeCafeItem(chainId: "fish", level: 1)
        b.cells[2] = MergeCafeItem(chainId: "fish", level: 1)
        let r = b.merge(from: 1, to: 2, chains: chains)
        XCTAssertEqual(r, .merged(newLevel: 2))
        XCTAssertNil(b.cells[1])
        XCTAssertEqual(b.cells[2], MergeCafeItem(chainId: "fish", level: 2))
    }

    func testMergeCrossChainInvalid() {
        var b = board()
        b.cells[1] = MergeCafeItem(chainId: "fish", level: 1)
        b.cells[2] = MergeCafeItem(chainId: "meat", level: 1)
        XCTAssertEqual(b.merge(from: 1, to: 2, chains: chains), .invalid)
        // 物品回原位(不变)
        XCTAssertEqual(b.cells[1], MergeCafeItem(chainId: "fish", level: 1))
        XCTAssertEqual(b.cells[2], MergeCafeItem(chainId: "meat", level: 1))
    }

    func testMergeCrossLevelInvalid() {
        var b = board()
        b.cells[1] = MergeCafeItem(chainId: "fish", level: 1)
        b.cells[2] = MergeCafeItem(chainId: "fish", level: 2)
        XCTAssertEqual(b.merge(from: 1, to: 2, chains: chains), .invalid)
    }

    func testMaxLevelCannotMerge() {
        var b = board()
        b.cells[1] = MergeCafeItem(chainId: "fish", level: 5)
        b.cells[2] = MergeCafeItem(chainId: "fish", level: 5)
        XCTAssertEqual(b.merge(from: 1, to: 2, chains: chains), .invalid)
    }

    func testGeneratorCannotBeMerged() {
        var b = board()
        b.cells[0] = nil // generator index 0
        b.cells[1] = MergeCafeItem(chainId: "fish", level: 1)
        XCTAssertEqual(b.merge(from: 1, to: 0, chains: chains), .invalid)
        XCTAssertEqual(b.merge(from: 0, to: 1, chains: chains), .invalid)
    }

    // MARK: 灶台产出
    func testSpawnConsumesEnergyAndPlaces() {
        var b = board(energy: 5)
        var rng = SeededRandom(seed: 3)
        let r = b.spawn(chains: chains, config: cfg, rng: &rng)
        if case .spawned(let idx) = r {
            XCTAssertNotEqual(idx, 0)
            XCTAssertNotNil(b.cells[idx])
            XCTAssertEqual(b.energy, 4)
        } else { XCTFail("应产出") }
    }

    func testSpawnNoEnergy() {
        var b = board(energy: 0)
        var rng = SeededRandom(seed: 3)
        XCTAssertEqual(b.spawn(chains: chains, config: cfg, rng: &rng), .noEnergy)
    }

    func testSpawnBoardFullNoEnergyConsumed() {
        var b = board(energy: 10)
        for i in b.cells.indices where i != 0 { b.cells[i] = MergeCafeItem(chainId: "fish", level: 1) }
        var rng = SeededRandom(seed: 3)
        XCTAssertEqual(b.spawn(chains: chains, config: cfg, rng: &rng), .boardFull)
        XCTAssertEqual(b.energy, 10, "满时不扣能量")
    }

    // MARK: 能量离线补算
    func testEnergyOfflineRegen() {
        var b = board(energy: 10)
        // 过去 35 分钟,每 10 分钟 +1 → +3
        let later = epoch.addingTimeInterval(35 * 60)
        b.regenerateEnergy(now: later, config: cfg)
        XCTAssertEqual(b.energy, 13)
    }

    func testEnergyCap() {
        var b = board(energy: 49)
        let later = epoch.addingTimeInterval(1000 * 60)
        b.regenerateEnergy(now: later, config: cfg)
        XCTAssertEqual(b.energy, cfg.energyCap)
    }

    func testEnergyClockRollbackNoGain() {
        var b = board(energy: 10)
        let earlier = epoch.addingTimeInterval(-60 * 60)
        b.regenerateEnergy(now: earlier, config: cfg)
        XCTAssertEqual(b.energy, 10, "回拨不刷能量")
    }

    func testEnergyRemainderPreserved() {
        var b = board(energy: 10)
        // 25 分钟 → +2,剩 5 分钟余数保留
        b.regenerateEnergy(now: epoch.addingTimeInterval(25 * 60), config: cfg)
        XCTAssertEqual(b.energy, 12)
        // 再过 5 分钟即满一个周期 → +1
        b.regenerateEnergy(now: epoch.addingTimeInterval(30 * 60), config: cfg)
        XCTAssertEqual(b.energy, 13)
    }

    // MARK: 订单交付
    func testDeliverRemovesItemAndRewards() {
        var b = board()
        b.cells[3] = MergeCafeItem(chainId: "fish", level: 4) // high 档
        var tracker = DailyRewardTracker(day: epoch)
        let order = MergeCafeOrder(id: "o1", chainId: "fish", level: 4, tier: "high", customerCatId: UUID(), bubble: "想吃鱼罐头喵…")
        let delivery = MergeCafeOrders.deliver(order: order, board: &b, tracker: &tracker, config: cfg, affinity: .default, now: epoch)
        XCTAssertNotNil(delivery)
        XCTAssertNil(b.cells[3], "交付后物品移除")
        XCTAssertEqual(delivery?.itemsRewarded["can"], 1)
        XCTAssertEqual(delivery?.affinityExp, 20, "high 档好感 = expPerFeed.can")
    }

    func testDeliverFailsWithoutMatchingItem() {
        var b = board()
        var tracker = DailyRewardTracker(day: epoch)
        let order = MergeCafeOrder(id: "o1", chainId: "fish", level: 4, tier: "high", customerCatId: nil, bubble: "")
        XCTAssertNil(MergeCafeOrders.deliver(order: order, board: &b, tracker: &tracker, config: cfg, affinity: .default, now: epoch))
    }

    func testDailyRewardCapWithholdsItemsButKeepsAffinity() {
        var b = board()
        var tracker = DailyRewardTracker(day: epoch)
        // dailyRewardCap can = 1;交付两个 high 订单
        b.cells[3] = MergeCafeItem(chainId: "fish", level: 4)
        b.cells[4] = MergeCafeItem(chainId: "fish", level: 4)
        let o1 = MergeCafeOrder(id: "o1", chainId: "fish", level: 4, tier: "high", customerCatId: nil, bubble: "")
        let d1 = MergeCafeOrders.deliver(order: o1, board: &b, tracker: &tracker, config: cfg, affinity: .default, now: epoch)!
        XCTAssertEqual(d1.itemsRewarded["can"], 1)
        XCTAssertFalse(d1.capped)

        let o2 = MergeCafeOrder(id: "o2", chainId: "fish", level: 4, tier: "high", customerCatId: nil, bubble: "")
        let d2 = MergeCafeOrders.deliver(order: o2, board: &b, tracker: &tracker, config: cfg, affinity: .default, now: epoch)!
        XCTAssertNil(d2.itemsRewarded["can"], "封顶后物品停发")
        XCTAssertTrue(d2.capped)
        XCTAssertEqual(d2.affinityExp, 20, "封顶后好感照加")
    }

    func testTierMapping() {
        XCTAssertEqual(MergeCafeOrders.tier(forLevel: 1), "low")
        XCTAssertEqual(MergeCafeOrders.tier(forLevel: 3), "mid")
        XCTAssertEqual(MergeCafeOrders.tier(forLevel: 5), "high")
    }

    func testSwapDailyLimit() {
        var tracker = DailyRewardTracker(day: epoch)
        tracker.orderSwaps = 3
        XCTAssertFalse(MergeCafeOrders.canSwap(tracker: tracker, dailyLimit: 3, now: epoch))
        // 跨天重置
        let nextDay = epoch.addingTimeInterval(24 * 3600)
        XCTAssertTrue(MergeCafeOrders.canSwap(tracker: tracker, dailyLimit: 3, now: nextDay))
    }

    // MARK: 包场特殊订单(T3.5)
    func testSpecialOrderNeedsTwoItems() {
        var b = board()
        var tracker = DailyRewardTracker(day: epoch)
        var rng = SeededRandom(seed: 5)
        let special = MergeCafeOrders.makeSpecialOrder(customerCatId: UUID(), customerName: "饭团", chains: chains, rng: &rng)
        XCTAssertEqual(special.requiredCount, 2)
        XCTAssertTrue(special.isSpecial)

        // 只有 1 件 → 交付失败,状态不变
        b.cells[10] = MergeCafeItem(chainId: special.chainId, level: special.level)
        XCTAssertNil(MergeCafeOrders.deliver(order: special, board: &b, tracker: &tracker, config: cfg, affinity: .default, now: epoch))
        XCTAssertNotNil(b.cells[10], "不足时不移除")

        // 补足 2 件 → 交付成功,移除 2 件
        b.cells[11] = MergeCafeItem(chainId: special.chainId, level: special.level)
        let delivery = MergeCafeOrders.deliver(order: special, board: &b, tracker: &tracker, config: cfg, affinity: .default, now: epoch)
        XCTAssertNotNil(delivery)
        XCTAssertNil(b.cells[10])
        XCTAssertNil(b.cells[11])
    }

    func testNormalOrderStillNeedsOne() {
        var b = board()
        var tracker = DailyRewardTracker(day: epoch)
        b.cells[7] = MergeCafeItem(chainId: "fish", level: 2)
        let order = MergeCafeOrder(id: "o", chainId: "fish", level: 2, tier: "low", customerCatId: nil, bubble: "")
        XCTAssertEqual(order.requiredCount, 1)
        XCTAssertNotNil(MergeCafeOrders.deliver(order: order, board: &b, tracker: &tracker, config: cfg, affinity: .default, now: epoch))
        XCTAssertNil(b.cells[7])
    }

    // MARK: 持久化(Codable)
    func testBoardRoundTripsCodable() throws {
        var b = board()
        b.cells[5] = MergeCafeItem(chainId: "meat", level: 2)
        let data = try JSONEncoder().encode(b)
        let decoded = try JSONDecoder().decode(MergeCafeBoard.self, from: data)
        XCTAssertEqual(decoded, b)
    }
}
