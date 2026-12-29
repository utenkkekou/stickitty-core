import XCTest
@testable import StickittyCore

final class FriendshipMatcherTests: XCTestCase {

    func testPairKeyOrderIndependent() {
        let a = UUID(), b = UUID()
        XCTAssertEqual(FriendshipMatcher.pairKey(a, b), FriendshipMatcher.pairKey(b, a))
    }

    func testPicksHighestAffinityPair() {
        let a = FriendCandidate(id: UUID(), affinityLevel: 5)
        let b = FriendCandidate(id: UUID(), affinityLevel: 4)
        let c = FriendCandidate(id: UUID(), affinityLevel: 1)
        let pair = FriendshipMatcher.pick(cats: [c, a, b], existingPairs: [])
        XCTAssertNotNil(pair)
        XCTAssertEqual(Set([pair!.0, pair!.1]), Set([a.id, b.id]))
    }

    func testExcludesExistingPair() {
        let a = FriendCandidate(id: UUID(), affinityLevel: 5)
        let b = FriendCandidate(id: UUID(), affinityLevel: 4)
        let c = FriendCandidate(id: UUID(), affinityLevel: 3)
        let existing: Set = [FriendshipMatcher.pairKey(a.id, b.id)]
        let pair = FriendshipMatcher.pick(cats: [a, b, c], existingPairs: existing)
        XCTAssertNotNil(pair)
        XCTAssertNotEqual(Set([pair!.0, pair!.1]), Set([a.id, b.id]), "已是朋友的组合应跳过")
        XCTAssertTrue(Set([pair!.0, pair!.1]).contains(a.id), "应取次高组合 a+c")
    }

    func testNilWhenFewerThanTwo() {
        XCTAssertNil(FriendshipMatcher.pick(cats: [FriendCandidate(id: UUID(), affinityLevel: 5)], existingPairs: []))
        XCTAssertNil(FriendshipMatcher.pick(cats: [], existingPairs: []))
    }

    func testNilWhenAllPaired() {
        let a = FriendCandidate(id: UUID(), affinityLevel: 5)
        let b = FriendCandidate(id: UUID(), affinityLevel: 4)
        let existing: Set = [FriendshipMatcher.pairKey(a.id, b.id)]
        XCTAssertNil(FriendshipMatcher.pick(cats: [a, b], existingPairs: existing))
    }
}
