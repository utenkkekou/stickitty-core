import XCTest
@testable import StickittyCore

final class ConfigLoaderTests: XCTestCase {

    func testBundledConfigLoads() {
        let cfg = ConfigLoader.bundled()
        XCTAssertEqual(cfg.capture.maxThrowsPerEncounter, 5)
        XCTAssertEqual(cfg.capture.baseCatchRate, 0.35, accuracy: 1e-9)
        XCTAssertEqual(cfg.affinity.levelThresholds, [0, 30, 80, 160, 280, 450])
        XCTAssertEqual(cfg.minigame.mergeCafe.boardSize, 6)
    }

    func testMissingKeysFallBackToDefault() throws {
        // 只给部分字段,缺失项应回退默认(不崩溃)
        let json = """
        { "capture": { "baseCatchRate": 0.5 } }
        """.data(using: .utf8)!
        let cfg = try ConfigLoader.decode(from: json)
        XCTAssertEqual(cfg.capture.baseCatchRate, 0.5, accuracy: 1e-9)
        XCTAssertEqual(cfg.capture.maxThrowsPerEncounter, 5, "缺失字段回退默认")
        XCTAssertEqual(cfg.economy.stepsPerFood, 1000, "缺失整段回退默认")
    }

    func testGarbageDataFallsBackToDefault() {
        let cfg = ConfigLoader.load(from: Data("not json".utf8))
        XCTAssertEqual(cfg, GameConfig.default)
    }

    func testEconomyGuaranteesMinimumDailyThrows() {
        // 经济防架空(验收 T2.1):0 步用户仅靠签到+新手礼包每日仍可获得 ≥3 次投掷所需道具
        let cfg = GameConfig.default
        let checkinFood = cfg.economy.dailyCheckinReward["food"] ?? 0
        XCTAssertGreaterThanOrEqual(checkinFood, 3, "每日签到猫粮应支撑 ≥3 次投掷")
    }
}

final class CatNameTests: XCTestCase {

    func testLibraryHasAtLeast50Unique() {
        XCTAssertGreaterThanOrEqual(CatNameGenerator.library.count, 50)
        XCTAssertTrue(CatNameGenerator.hasNoDuplicates, "名字库无重复")
    }

    func testDeterministicRandomName() {
        var rng1 = SeededRandom(seed: 99)
        var rng2 = SeededRandom(seed: 99)
        XCTAssertEqual(CatNameGenerator.random(using: &rng1), CatNameGenerator.random(using: &rng2))
    }

    func testValidatorEmpty() {
        XCTAssertEqual(NameValidator.validate("   "), .empty)
    }

    func testValidatorTooLong() {
        let long = String(repeating: "猫", count: 13)
        XCTAssertEqual(NameValidator.validate(long), .tooLong(max: 12))
    }

    func testValidatorSensitiveWord() {
        XCTAssertEqual(NameValidator.validate("系统管理员"), .containsSensitiveWord)
    }

    func testValidatorAcceptsEmojiAndCounts() {
        // emoji 视为 1 字符,应可用
        if case .valid(let s) = NameValidator.validate("小猫🐱") {
            XCTAssertEqual(s, "小猫🐱")
        } else {
            XCTFail("emoji 名应合法")
        }
    }

    func testValidatorAtLimit() {
        let twelve = String(repeating: "喵", count: 12)
        XCTAssertEqual(NameValidator.validate(twelve), .valid(twelve))
    }
}
