import XCTest
@testable import StickittyCore

final class AnniversarySchedulerTests: XCTestCase {

    var cal: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Asia/Shanghai")!
        return c
    }

    private func date(_ y: Int, _ mo: Int, _ d: Int) -> Date {
        cal.date(from: DateComponents(year: y, month: mo, day: d, hour: 12))!
    }

    func testAnniversaryDateAtNineAM() {
        let first = date(2026, 1, 1)
        let ann = AnniversaryScheduler.anniversaryDate(firstMetAt: first, milestone: 30, calendar: cal)
        let comps = cal.dateComponents([.year, .month, .day, .hour], from: ann)
        XCTAssertEqual(comps.month, 1)
        XCTAssertEqual(comps.day, 31)   // 1/1 + 30 天
        XCTAssertEqual(comps.hour, 9)
    }

    func testUpcomingExcludesPastAndNotified() {
        let first = date(2026, 1, 1)
        let now = date(2026, 2, 15)   // 已过 30 天(1/31),未过 100/365
        let upcoming = AnniversaryScheduler.upcoming(firstMetAt: first, now: now, notifiedMilestones: [], calendar: cal)
        XCTAssertEqual(upcoming.map(\.milestoneDays), [100, 365])

        let withNotified = AnniversaryScheduler.upcoming(firstMetAt: first, now: now, notifiedMilestones: [100], calendar: cal)
        XCTAssertEqual(withNotified.map(\.milestoneDays), [365])
    }

    func testDueMilestones() {
        let first = date(2026, 1, 1)
        let now = date(2026, 4, 15)   // 已过 30(1/31)与 100(4/11)
        XCTAssertEqual(AnniversaryScheduler.due(firstMetAt: first, now: now, notifiedMilestones: [], calendar: cal), [30, 100])
        XCTAssertEqual(AnniversaryScheduler.due(firstMetAt: first, now: now, notifiedMilestones: [30], calendar: cal), [100])
    }

    func testMessages() {
        XCTAssertTrue(AnniversaryScheduler.message(catName: "饭团", milestone: 30).contains("饭团"))
        XCTAssertTrue(AnniversaryScheduler.message(catName: "饭团", milestone: 365).contains("一年"))
    }
}

final class NotificationBudgetTests: XCTestCase {
    let now = Date(timeIntervalSince1970: 1_700_000_000)

    func testSentInLastWeek() {
        let dates = [
            now.addingTimeInterval(-1 * 24 * 3600),
            now.addingTimeInterval(-6 * 24 * 3600),
            now.addingTimeInterval(-8 * 24 * 3600)   // 超过 7 天,不计
        ]
        XCTAssertEqual(NotificationBudget.sentInLastWeek(sentDates: dates, now: now), 2)
    }

    func testRemainingAndCap() {
        let dates = [now.addingTimeInterval(-3600), now.addingTimeInterval(-7200), now.addingTimeInterval(-10800)]
        XCTAssertEqual(NotificationBudget.remaining(sentDates: dates, now: now), 0)
        XCTAssertFalse(NotificationBudget.canSend(sentDates: dates, now: now))
    }

    func testCanSendWhenUnderCap() {
        XCTAssertTrue(NotificationBudget.canSend(sentDates: [now], now: now))
        XCTAssertEqual(NotificationBudget.remaining(sentDates: [now], now: now), 2)
    }
}
