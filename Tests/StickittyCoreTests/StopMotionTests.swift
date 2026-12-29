import XCTest
@testable import StickittyCore

final class StopMotionLibraryTests: XCTestCase {

    // 验收 T3.4:≥ 10 个动作,配置表驱动。
    func testAtLeastTenActions() {
        XCTAssertGreaterThanOrEqual(StopMotionLibrary.all.count, 10)
    }

    func testActionsAreSixToEightFps() {
        for a in StopMotionLibrary.all {
            XCTAssertTrue((6...8).contains(a.fps), "\(a.id) fps 应在 6–8")
            XCTAssertGreaterThan(a.frames, 1)
        }
    }

    func testLookupById() {
        XCTAssertEqual(StopMotionLibrary.action("sleep")?.displayName, "打盹")
        XCTAssertNil(StopMotionLibrary.action("nonexistent"))
    }

    func testFrameDuration() {
        let a = StopMotionLibrary.action("idle_breathe")!
        XCTAssertEqual(a.frameDuration, 1.0 / 7.0, accuracy: 1e-9)
    }
}

final class SanctuaryBehaviorTests: XCTestCase {

    // 高好感(Lv4+)才会求摸;低好感不触发(验收 T3.1)
    func testBegPetOnlyHighAffinity() {
        let low = SanctuaryBehavior.weights(personality: "黏人", affinityLevel: 2)
        XCTAssertEqual(low[.begPet], 0)
        let high = SanctuaryBehavior.weights(personality: "黏人", affinityLevel: 4)
        XCTAssertGreaterThan(high[.begPet] ?? 0, 0)
    }

    func testPersonalityShiftsWeights() {
        let lazy = SanctuaryBehavior.weights(personality: "慵懒", affinityLevel: 1)
        let lively = SanctuaryBehavior.weights(personality: "活泼", affinityLevel: 1)
        XCTAssertGreaterThan(lazy[.nap] ?? 0, lively[.nap] ?? 0)
        XCTAssertGreaterThan(lively[.play] ?? 0, lazy[.play] ?? 0)
    }

    func testWeightedPickDeterministic() {
        let w = SanctuaryBehavior.weights(personality: "活泼", affinityLevel: 5)
        var rng1 = SeededRandom(seed: 7), rng2 = SeededRandom(seed: 7)
        XCTAssertEqual(SanctuaryBehavior.pick(weights: w, using: &rng1),
                       SanctuaryBehavior.pick(weights: w, using: &rng2))
    }

    func testPickRespectsZeroWeight() {
        // 低好感下 begPet 权重 0,大量抽样不应出现
        let w = SanctuaryBehavior.weights(personality: "高冷", affinityLevel: 1)
        var rng = SeededRandom(seed: 3)
        for _ in 0..<500 {
            XCTAssertNotEqual(SanctuaryBehavior.pick(weights: w, using: &rng), .begPet)
        }
    }

    func testInteractionProfileToyResponses() {
        XCTAssertEqual(SanctuaryBehavior.interactionProfile(personality: "活泼", affinityLevel: 1).toyResponse, .chase)
        XCTAssertEqual(SanctuaryBehavior.interactionProfile(personality: "安静观察", affinityLevel: 3).toyResponse, .watch)
        XCTAssertEqual(SanctuaryBehavior.interactionProfile(personality: "胆小", affinityLevel: 1).toyResponse, .retreat)
        XCTAssertEqual(SanctuaryBehavior.interactionProfile(personality: "胆小", affinityLevel: 3).toyResponse, .watch)
    }

    func testFoodInterestCanDifferFromToyInterest() {
        let foodie = SanctuaryBehavior.interactionProfile(personality: "贪吃", affinityLevel: 2)
        let lively = SanctuaryBehavior.interactionProfile(personality: "活泼", affinityLevel: 2)

        XCTAssertEqual(foodie.toyResponse, .ignore)
        XCTAssertGreaterThan(foodie.foodInterest, lively.foodInterest)
        XCTAssertGreaterThan(foodie.foodSpeed, lively.foodSpeed)
    }
}
