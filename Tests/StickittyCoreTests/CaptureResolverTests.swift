import XCTest
@testable import StickittyCore

final class CaptureResolverTests: XCTestCase {

    let config = CaptureConfig.default

    // MARK: 状态转移

    func testHitLandingScaresAndPenalizes() {
        let (state, bonus) = CaptureResolver.stateTransition(from: .idle, zone: .hit, config: config)
        XCTAssertEqual(state, .scared)
        XCTAssertEqual(bonus, -config.scaredPenalty, accuracy: 1e-9)
    }

    func testFrontLandingCalmsAndBonuses() {
        let (state, bonus) = CaptureResolver.stateTransition(from: .idle, zone: .front, config: config)
        XCTAssertEqual(state, .calm)
        XCTAssertEqual(bonus, config.calmHitBonus, accuracy: 1e-9)
    }

    func testFarLandingAlerts() {
        let (state, bonus) = CaptureResolver.stateTransition(from: .idle, zone: .far, config: config)
        XCTAssertEqual(state, .alert)
        XCTAssertEqual(bonus, 0, accuracy: 1e-9)
    }

    // MARK: 命中率计算

    func testCatchChanceCombinesBonuses() {
        var s = EncounterState()
        // can(0.25) + calmHitBonus(0.10) + base(0.35) = 0.70
        let chance = CaptureResolver.catchChance(state: s, stateBonus: config.calmHitBonus, item: .can, config: config)
        XCTAssertEqual(chance, 0.70, accuracy: 1e-9)

        // 擦肩而过再遇 +0.10
        s.isMissedRetry = true
        let retryChance = CaptureResolver.catchChance(state: s, stateBonus: config.calmHitBonus, item: .can, config: config)
        XCTAssertEqual(retryChance, 0.80, accuracy: 1e-9)
    }

    func testCatchChanceClampedToRange() {
        let s = EncounterState()
        // 人为超界配置
        var big = config; big.baseCatchRate = 2.0
        XCTAssertEqual(CaptureResolver.catchChance(state: s, stateBonus: 0, item: .food, config: big), 1.0, accuracy: 1e-9)
        var neg = config; neg.baseCatchRate = -1.0
        XCTAssertEqual(CaptureResolver.catchChance(state: s, stateBonus: 0, item: .food, config: neg), 0.0, accuracy: 1e-9)
    }

    // MARK: 逃跑条件

    func testTwoScaredHitsFlee() {
        var s = EncounterState()
        var rng = SeededRandom(seed: 42)
        let first = CaptureResolver.resolveThrow(state: s, input: .init(item: .food, zone: .hit), config: config, rng: &rng)
        s = first.state
        XCTAssertEqual(s.scaredCount, 1)
        // 第一次砸中还不到阈值(2),应可继续或成功但不因惊吓逃跑
        if case .fled(let r) = first.result { XCTAssertNotEqual(r, .scaredOut) }

        let second = CaptureResolver.resolveThrow(state: s, input: .init(item: .food, zone: .hit), config: config, rng: &rng)
        XCTAssertEqual(second.result, .fled(reason: .scaredOut), "scared 累计达 2 必逃跑")
    }

    func testFiveMissesFlee() {
        // 用 food(itemBonus 0)+ far(无加成)使命中率 = baseCatchRate 0.35。
        // 固定种子下逐次投掷,确保投满 5 次未中会逃跑;找一个必然 5 连 miss 的种子。
        let seed = seedProducingConsecutiveMisses(count: 5, chance: config.baseCatchRate)
        var rng = SeededRandom(seed: seed)
        var s = EncounterState()
        var lastResult: ThrowResult = .continued(catchChance: 0, rolled: 0)
        for _ in 0..<5 {
            let out = CaptureResolver.resolveThrow(state: s, input: .init(item: .food, zone: .far), config: config, rng: &rng)
            s = out.state
            lastResult = out.result
        }
        XCTAssertEqual(lastResult, .fled(reason: .throwsExhausted), "5 次投掷未中必逃跑")
        XCTAssertEqual(s.throwsUsed, 5)
    }

    // MARK: 概率区间(固定种子,大样本落在期望 ±5%)

    func testCatchRateWithinExpectedInterval() {
        // 单次投掷成功率应接近 baseCatchRate(food + far)。
        let trials = 20_000
        var success = 0
        var rng = SeededRandom(seed: 12345)
        for _ in 0..<trials {
            var s = EncounterState()
            let out = CaptureResolver.resolveThrow(state: s, input: .init(item: .food, zone: .far), config: config, rng: &rng)
            s = out.state
            if case .captured = out.result { success += 1 }
        }
        let rate = Double(success) / Double(trials)
        XCTAssertEqual(rate, config.baseCatchRate, accuracy: 0.05, "捕获率应落在期望 ±5%")
    }

    func testFirstCapturePolicyGuaranteesFirstThrow() {
        let tutorial = FirstCapturePolicy.adjustedConfig(config, capturedCatCount: 0)
        var rng = SeededRandom(seed: 1)
        let outcome = CaptureResolver.resolveThrow(
            state: EncounterState(),
            input: .init(item: .food, zone: .hit),
            config: tutorial,
            rng: &rng
        )
        guard case .captured(let chance, _) = outcome.result else {
            return XCTFail("首次投掷应保底捕获")
        }
        XCTAssertEqual(chance, 1, accuracy: 1e-9)
    }

    func testFirstCapturePolicyLeavesLaterEncountersUnchanged() {
        XCTAssertEqual(FirstCapturePolicy.adjustedConfig(config, capturedCatCount: 1), config)
    }

    // 辅助:寻找能连续产出 `count` 次 miss(roll >= chance)的种子。
    private func seedProducingConsecutiveMisses(count: Int, chance: Double) -> UInt64 {
        for seed in UInt64(1)...UInt64(100_000) {
            var rng = SeededRandom(seed: seed)
            var ok = true
            for _ in 0..<count where Double.random(in: 0..<1, using: &rng) < chance {
                ok = false; break
            }
            if ok { return seed }
        }
        return 1
    }
}
