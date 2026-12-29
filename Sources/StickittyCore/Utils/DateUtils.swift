import Foundation

// MARK: - DateUtils
// 日期跨天判定(tasks.md 1.5 强制单测)。以「用户本地时区的自然日」为准:
// 23:59 与次日 00:01 属于两天(验收 T2.1)。Calendar 显式传入以便测试固定时区。

public enum DateUtils {

    /// 两个时间是否处于同一自然日(按给定 Calendar 的时区)。
    public static func isSameDay(_ a: Date, _ b: Date, calendar: Calendar = .current) -> Bool {
        calendar.isDate(a, inSameDayAs: b)
    }

    /// 相差的自然日天数(b 相对 a),同日为 0。
    public static func dayDelta(from a: Date, to b: Date, calendar: Calendar = .current) -> Int {
        let sa = calendar.startOfDay(for: a)
        let sb = calendar.startOfDay(for: b)
        return calendar.dateComponents([.day], from: sa, to: sb).day ?? 0
    }

    /// 认识天数(首次相遇到今天,同日为 0)。用于记忆文案「你们认识 N 天啦」。
    public static func daysKnown(since first: Date, now: Date = Date(), calendar: Calendar = .current) -> Int {
        max(0, dayDelta(from: first, to: now, calendar: calendar))
    }

    /// 是否允许进行「每日一次」的操作(签到 / 每日首次抚摸)。
    /// lastDate 为空视为允许;否则要求 now 与 lastDate 不在同一自然日。
    /// 同时防系统时间回拨:若 now 早于 lastDate 也不允许。
    public static func isNewDay(now: Date, lastDate: Date?, calendar: Calendar = .current) -> Bool {
        guard let last = lastDate else { return true }
        if now < last { return false } // 时间回拨保护
        return !isSameDay(now, last, calendar: calendar)
    }
}
