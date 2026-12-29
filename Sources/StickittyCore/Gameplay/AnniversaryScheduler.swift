import Foundation

// MARK: - AnniversaryScheduler(纪念日调度 · T3.3)
// 纯逻辑:30/100/365 天纪念日的到期判定与未来日期计算,以及每周推送上限(≤3)预算。
// 通知投递在 App 层(UNUserNotificationCenter);此处只做可测的时间与配额计算。

public struct Anniversary: Sendable, Equatable {
    public let milestoneDays: Int
    public let date: Date
    public init(milestoneDays: Int, date: Date) {
        self.milestoneDays = milestoneDays
        self.date = date
    }
}

public enum AnniversaryScheduler {

    public static let milestoneDays = [30, 100, 365]

    /// 某里程碑的纪念日日期 = 首次相遇当天 + N 天(取当日 09:00 作为推送点)。
    public static func anniversaryDate(firstMetAt: Date, milestone: Int, calendar: Calendar = .current) -> Date {
        let start = calendar.startOfDay(for: firstMetAt)
        let day = calendar.date(byAdding: .day, value: milestone, to: start) ?? start
        return calendar.date(bySettingHour: 9, minute: 0, second: 0, of: day) ?? day
    }

    /// 未来(now 之后)尚未通知的纪念日,按时间升序。用于排程。
    public static func upcoming(
        firstMetAt: Date,
        now: Date,
        notifiedMilestones: Set<Int>,
        calendar: Calendar = .current
    ) -> [Anniversary] {
        milestoneDays
            .filter { !notifiedMilestones.contains($0) }
            .map { Anniversary(milestoneDays: $0, date: anniversaryDate(firstMetAt: firstMetAt, milestone: $0, calendar: calendar)) }
            .filter { $0.date > now }
            .sorted { $0.date < $1.date }
    }

    /// 已到期(now 已过纪念日点)但未通知的里程碑。用于补发判定 / 测试。
    public static func due(
        firstMetAt: Date,
        now: Date,
        notifiedMilestones: Set<Int>,
        calendar: Calendar = .current
    ) -> [Int] {
        milestoneDays
            .filter { !notifiedMilestones.contains($0) }
            .filter { anniversaryDate(firstMetAt: firstMetAt, milestone: $0, calendar: calendar) <= now }
            .sorted()
    }

    /// 纪念日文案。
    public static func message(catName: String, milestone: Int) -> String {
        switch milestone {
        case 30:  return "你和\(catName)认识 30 天啦,去手账里看看它吧"
        case 100: return "100 天了!\(catName)已经是你的老朋友了"
        case 365: return "整整一年!谢谢\(catName)陪你走过这一年"
        default:  return "你和\(catName)又多了一个纪念日"
        }
    }
}

// MARK: - 每周推送预算(全局 ≤ 3 条 / 周)
public enum NotificationBudget {

    /// 最近 7 天内已发送条数。
    public static func sentInLastWeek(sentDates: [Date], now: Date) -> Int {
        let weekAgo = now.addingTimeInterval(-7 * 24 * 3600)
        return sentDates.filter { $0 > weekAgo && $0 <= now }.count
    }

    /// 本周还能发送几条。
    public static func remaining(sentDates: [Date], now: Date, weeklyCap: Int = 3) -> Int {
        max(0, weeklyCap - sentInLastWeek(sentDates: sentDates, now: now))
    }

    public static func canSend(sentDates: [Date], now: Date, weeklyCap: Int = 3) -> Bool {
        remaining(sentDates: sentDates, now: now, weeklyCap: weeklyCap) > 0
    }
}
