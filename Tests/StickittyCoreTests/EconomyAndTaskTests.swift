import XCTest
@testable import StickittyCore

final class EconomyCalcTests: XCTestCase {
    let cfg = EconomyConfig.default // stepsPerFood 1000, cap 5

    func testFoodFromSteps() {
        XCTAssertEqual(EconomyCalc.foodFromSteps(steps: 3500, alreadyExchangedToday: 0, config: cfg), 3)
    }

    func testFoodFromStepsCapped() {
        XCTAssertEqual(EconomyCalc.foodFromSteps(steps: 99_000, alreadyExchangedToday: 0, config: cfg), 5)
    }

    func testFoodFromStepsRespectsAlreadyExchanged() {
        XCTAssertEqual(EconomyCalc.foodFromSteps(steps: 99_000, alreadyExchangedToday: 4, config: cfg), 1)
        XCTAssertEqual(EconomyCalc.foodFromSteps(steps: 99_000, alreadyExchangedToday: 5, config: cfg), 0)
    }

    func testZeroStepUserStillHasThrows() {
        // 0 步用户仅靠签到应有 ≥3 猫粮(验收 T2.1)
        XCTAssertGreaterThanOrEqual(cfg.dailyCheckinReward["food"] ?? 0, 3)
    }

    func testMinigameDoesNotOutpaceOuting() {
        // 经济防架空:小铺猫粮封顶 < 签到+步数满额(验收 T2.7)
        XCTAssertTrue(EconomyCalc.minigameDoesNotOutpaceOuting(economy: .default, mergeCafe: .default))
    }
}

final class DexTaskTests: XCTestCase {

    func testClaimableByCaptureCount() {
        let claimable = DexTaskCatalog.claimable(capturedCats: 5, totalPets: 0, claimedIds: [])
        let ids = Set(claimable.map(\.id))
        XCTAssertTrue(ids.contains("capture_1"))
        XCTAssertTrue(ids.contains("capture_5"))
        XCTAssertFalse(ids.contains("capture_10"))
    }

    func testClaimedTasksExcluded() {
        let claimable = DexTaskCatalog.claimable(capturedCats: 5, totalPets: 0, claimedIds: ["capture_1", "capture_5"])
        XCTAssertTrue(claimable.isEmpty)
    }

    func testPetTasks() {
        let claimable = DexTaskCatalog.claimable(capturedCats: 0, totalPets: 10, claimedIds: [])
        XCTAssertEqual(claimable.map(\.id), ["pet_10"])
    }

    func testProgressClamped() {
        let task = DexTaskCatalog.all.first { $0.id == "capture_5" }!
        XCTAssertEqual(DexTaskCatalog.progress(task, capturedCats: 3, totalPets: 0), 3)
        XCTAssertEqual(DexTaskCatalog.progress(task, capturedCats: 99, totalPets: 0), 5)
    }
}

final class ReunionMatcherTests: XCTestCase {

    func testMatchSameProfileAndGeohash() {
        let id = UUID()
        let cats = [ReunionCandidate(id: id, colorProfile: "orange", geohash: "wtw3sm", name: "橘子")]
        let match = ReunionMatcher.match(newColorProfile: "orange", newGeohash: "wtw3sm", among: cats)
        XCTAssertEqual(match?.id, id)
    }

    func testNoMatchDifferentGeohash() {
        let cats = [ReunionCandidate(id: UUID(), colorProfile: "orange", geohash: "wtw3sm", name: "橘子")]
        XCTAssertNil(ReunionMatcher.match(newColorProfile: "orange", newGeohash: "zzzzzz", among: cats))
    }

    func testNoMatchDifferentProfile() {
        let cats = [ReunionCandidate(id: UUID(), colorProfile: "black", geohash: "wtw3sm", name: "小黑")]
        XCTAssertNil(ReunionMatcher.match(newColorProfile: "orange", newGeohash: "wtw3sm", among: cats))
    }

    func testNoMatchWhenNewGeohashNil() {
        let cats = [ReunionCandidate(id: UUID(), colorProfile: "orange", geohash: "wtw3sm", name: "橘子")]
        XCTAssertNil(ReunionMatcher.match(newColorProfile: "orange", newGeohash: nil, among: cats))
    }
}
