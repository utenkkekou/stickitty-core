import XCTest
@testable import StickittyCore

final class AffinityCalculatorTests: XCTestCase {

    let config = AffinityConfig.default // thresholds [0,30,80,160,280,450]

    func testLevelFromExp() {
        let t = config.levelThresholds
        XCTAssertEqual(AffinityCalculator.level(forExp: 0, thresholds: t), 1)
        XCTAssertEqual(AffinityCalculator.level(forExp: 29, thresholds: t), 1)
        XCTAssertEqual(AffinityCalculator.level(forExp: 30, thresholds: t), 2)
        XCTAssertEqual(AffinityCalculator.level(forExp: 79, thresholds: t), 2)
        XCTAssertEqual(AffinityCalculator.level(forExp: 450, thresholds: t), 6)
        XCTAssertEqual(AffinityCalculator.level(forExp: 9999, thresholds: t), 6)
    }

    func testFeedGainsExpByItem() {
        var state = AffinityState()
        let out = AffinityCalculator.apply(source: .feed(.can), to: state, config: config)
        XCTAssertEqual(out.gained, 20)
        XCTAssertEqual(out.state.exp, 20)
        XCTAssertEqual(out.state.level, 1)
        XCTAssertFalse(out.leveledUp)
    }

    func testFeedCrossesSingleLevel() {
        // exp 279(Lv4)喂 can(+20)=299,越过 280 门槛 → Lv5
        let state = AffinityState(exp: 279, level: 4)
        let out = AffinityCalculator.apply(source: .feed(.can), to: state, config: config)
        XCTAssertEqual(out.state.exp, 299)
        XCTAssertEqual(out.state.level, 5)
        XCTAssertTrue(out.leveledUp)
        XCTAssertEqual(out.newLevels, [5])
    }

    func testSingleGainCanCrossMultipleLevels() {
        // 用紧凑门槛验证「一次加成跨多级」能力
        var cfg = config
        cfg.levelThresholds = [0, 5, 10, 15, 20]
        cfg.expPerFeed = ["can": 20]
        let out = AffinityCalculator.apply(source: .feed(.can), to: AffinityState(), config: cfg)
        XCTAssertEqual(out.state.level, 5)
        XCTAssertTrue(out.leveledUp)
        XCTAssertEqual(out.newLevels, [2, 3, 4, 5])
    }

    func testMultiLevelJumpFromZero() {
        // 从 0 直接注入大经验模拟连续喂食累计:验证可一次跨多级
        var state = AffinityState()
        // 手动堆到 160(通过多次 can)
        for _ in 0..<8 { state = AffinityCalculator.apply(source: .feed(.can), to: state, config: config).state }
        // 8 * 20 = 160 → Lv4
        XCTAssertEqual(state.exp, 160)
        XCTAssertEqual(state.level, 4)
    }

    func testPetDailyCap() {
        var state = AffinityState()
        // expPerPet 2, dailyPetExpCap 10 → 最多 5 次有效
        var gainedTotal = 0
        for _ in 0..<8 {
            let out = AffinityCalculator.apply(source: .pet, to: state, config: config)
            state = out.state
            gainedTotal += out.gained
        }
        XCTAssertEqual(state.dailyPetExp, 10, "抚摸日经验封顶 10")
        XCTAssertEqual(gainedTotal, 10)
    }

    func testLevelNeverDecreases() {
        var state = AffinityState(exp: 100, level: 3)
        // 即便按 exp 解算是 Lv3,已有 level 3 不应降
        let out = AffinityCalculator.apply(source: .pet, to: state, config: config)
        XCTAssertGreaterThanOrEqual(out.state.level, 3)
    }

    func testReunionExp() {
        let out = AffinityCalculator.apply(source: .reunion, to: AffinityState(), config: config)
        XCTAssertEqual(out.gained, config.expPerReunion)
    }
}
