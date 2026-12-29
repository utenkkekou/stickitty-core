import XCTest
@testable import StickittyCore

final class ItemLedgerTests: XCTestCase {

    func testCreditIncreasesBalance() throws {
        var ledger = ItemLedger()
        try ledger.credit("food", 3, reason: "checkin")
        try ledger.credit("food", 2, reason: "task")
        XCTAssertEqual(ledger.balance(of: "food"), 5)
    }

    func testDebitDecreasesBalance() throws {
        var ledger = ItemLedger()
        try ledger.credit("can", 5, reason: "gift")
        try ledger.debit("can", 2, reason: "capture_throw")
        XCTAssertEqual(ledger.balance(of: "can"), 3)
    }

    func testDebitInsufficientThrowsAndKeepsBalance() throws {
        var ledger = ItemLedger()
        try ledger.credit("sausage", 1, reason: "gift")
        XCTAssertThrowsError(try ledger.debit("sausage", 2, reason: "capture_throw")) { error in
            XCTAssertEqual(error as? LedgerError, .insufficientBalance(itemType: "sausage", have: 1, want: 2))
        }
        XCTAssertEqual(ledger.balance(of: "sausage"), 1, "余额不足时库存不变")
    }

    func testNoNegativeBalance() throws {
        var ledger = ItemLedger()
        XCTAssertThrowsError(try ledger.debit("food", 1, reason: "x"))
        XCTAssertEqual(ledger.balance(of: "food"), 0)
    }

    func testNonPositiveQuantityRejected() {
        var ledger = ItemLedger()
        XCTAssertThrowsError(try ledger.credit("food", 0, reason: "x"))
        XCTAssertThrowsError(try ledger.debit("food", -3, reason: "x"))
    }

    // 对账不变式:任意操作序列后 Σdelta == 当前库存(验收 T2.1)
    func testReconciliationAfterRandomSequence() throws {
        var ledger = ItemLedger()
        var rng = SeededRandom(seed: 777)
        let types = ["food", "sausage", "can", "water", "toy"]
        for _ in 0..<2_000 {
            let type = types[Int.random(in: 0..<types.count, using: &rng)]
            let qty = Int.random(in: 1...5, using: &rng)
            if Bool.random(using: &rng) {
                try ledger.credit(type, qty, reason: "test_credit")
            } else {
                // 允许失败(余额不足),失败后库存应不变
                try? ledger.debit(type, qty, reason: "test_debit")
            }
            XCTAssertTrue(ledger.reconciles(), "每步后都应对账平")
        }
        XCTAssertTrue(ledger.reconciles())
    }
}
