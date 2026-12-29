import XCTest
@testable import StickittyCore

final class DateUtilsTests: XCTestCase {

    // 固定东八区,避免测试机时区影响
    var cal: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Asia/Shanghai")!
        return c
    }

    private func date(_ y: Int, _ mo: Int, _ d: Int, _ h: Int, _ mi: Int) -> Date {
        var c = DateComponents()
        c.year = y; c.month = mo; c.day = d; c.hour = h; c.minute = mi
        return cal.date(from: c)!
    }

    func testSameDay() {
        let a = date(2026, 7, 3, 0, 1)
        let b = date(2026, 7, 3, 23, 59)
        XCTAssertTrue(DateUtils.isSameDay(a, b, calendar: cal))
    }

    func test2359And0001AreTwoDays() {
        let a = date(2026, 7, 3, 23, 59)
        let b = date(2026, 7, 4, 0, 1)
        XCTAssertFalse(DateUtils.isSameDay(a, b, calendar: cal))
        XCTAssertTrue(DateUtils.isNewDay(now: b, lastDate: a, calendar: cal), "跨自然日应算新的一天")
    }

    func testIsNewDayNilLast() {
        XCTAssertTrue(DateUtils.isNewDay(now: date(2026, 7, 3, 8, 0), lastDate: nil, calendar: cal))
    }

    func testIsNewDaySameDayFalse() {
        let last = date(2026, 7, 3, 8, 0)
        let now = date(2026, 7, 3, 20, 0)
        XCTAssertFalse(DateUtils.isNewDay(now: now, lastDate: last, calendar: cal), "同日不可重复领取")
    }

    func testClockRollbackBlocked() {
        // 系统时间回拨:now 早于 last,不允许重复领取
        let last = date(2026, 7, 3, 12, 0)
        let now = date(2026, 7, 2, 12, 0)
        XCTAssertFalse(DateUtils.isNewDay(now: now, lastDate: last, calendar: cal), "时间回拨不能刷")
    }

    func testDaysKnown() {
        let first = date(2026, 1, 1, 10, 0)
        let now = date(2026, 1, 11, 9, 0)
        XCTAssertEqual(DateUtils.daysKnown(since: first, now: now, calendar: cal), 10)
    }
}
