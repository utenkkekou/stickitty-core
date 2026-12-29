import XCTest
@testable import StickittyCore

final class GenerationPolicyTests: XCTestCase {

    // 失败自动重试 2 次(1 初始 + 2 重试 = 3 次)
    func testRetriesTwiceThenFailsFinal() {
        XCTAssertEqual(GenerationPolicy.afterFailure(attempt: 1), .retry)
        XCTAssertEqual(GenerationPolicy.afterFailure(attempt: 2), .retry)
        XCTAssertEqual(GenerationPolicy.afterFailure(attempt: 3), .failedFinal)
        XCTAssertEqual(GenerationPolicy.afterFailure(attempt: 4), .failedFinal)
    }

    func testShouldAttempt() {
        XCTAssertTrue(GenerationPolicy.shouldAttempt(attemptCount: 0))
        XCTAssertTrue(GenerationPolicy.shouldAttempt(attemptCount: 2))
        XCTAssertFalse(GenerationPolicy.shouldAttempt(attemptCount: 3))
    }

    // 彻底失败后占位贴纸转正:UI 仍可展示,不出现错误
    func testFailedIsStillDisplayable() {
        XCTAssertTrue(GenerationPolicy.isDisplayable(.ready))
        XCTAssertTrue(GenerationPolicy.isDisplayable(.failed), "占位贴纸转正:失败也当作可展示")
        XCTAssertFalse(GenerationPolicy.isDisplayable(.pending))
        XCTAssertFalse(GenerationPolicy.isDisplayable(.generating))
    }

    // 模拟一次完整的重试直至转正的尝试序列
    func testFullFailureSequenceExhausts() {
        var attempt = 0
        var finalOutcome: GenerationOutcome = .retry
        while GenerationPolicy.shouldAttempt(attemptCount: attempt) {
            attempt += 1
            finalOutcome = GenerationPolicy.afterFailure(attempt: attempt)  // 每次都失败
        }
        XCTAssertEqual(attempt, GenerationPolicy.maxAttempts)
        XCTAssertEqual(finalOutcome, .failedFinal)
    }
}
