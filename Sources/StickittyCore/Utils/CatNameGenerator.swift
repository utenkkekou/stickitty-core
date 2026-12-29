import Foundation

// MARK: - CatNameGenerator
// 随机猫名生成器(tasks.md T1.1:准备 50+ 可爱中文名字库,无重复、无不雅词)。
// 取名弹窗骰子按钮调用 random();用户自定义名走 NameValidator 校验。

public enum CatNameGenerator {

    /// 60 个可爱中文名(> 50,已去重、无不雅词)。
    public static let library: [String] = [
        "饭团", "团子", "汤圆", "布丁", "奶盖", "芝士", "可乐", "雪碧", "橘子", "柚子",
        "糯米", "年糕", "麻薯", "豆沙", "花卷", "包子", "饺子", "馒头", "松饼", "泡芙",
        "拿铁", "摩卡", "抹茶", "红豆", "芋圆", "椰果", "波波", "西米", "奶茶", "咖啡",
        "毛豆", "土豆", "地瓜", "南瓜", "栗子", "核桃", "杏仁", "腰果", "花生", "瓜子",
        "阿黄", "小黑", "小白", "灰灰", "点点", "斑斑", "咪咪", "喵喵", "球球", "胖胖",
        "乖乖", "肉肉", "软软", "糖糖", "甜甜", "闹闹", "皮皮", "豆豆", "呆呆", "元宝"
    ]

    /// 用系统随机源取一个名字。
    public static func random() -> String {
        library.randomElement() ?? "喵喵"
    }

    /// 用确定性随机源取一个名字(便于测试与「重现骰子」)。
    public static func random<R: RandomNumberGenerator>(using rng: inout R) -> String {
        let idx = Int.random(in: 0..<library.count, using: &rng)
        return library[idx]
    }

    /// 校验名字库无重复。
    public static var hasNoDuplicates: Bool {
        Set(library).count == library.count
    }
}

// MARK: - NameValidator
// 取名校验(tasks.md T1.5:限 12 字符、敏感词过滤、emoji 可用)。

public enum NameValidator {

    public enum Result: Equatable {
        case valid(String)
        case empty
        case tooLong(max: Int)
        case containsSensitiveWord
    }

    /// MVP 敏感词占位表;上线前应替换为完整词库或服务端校验。
    public static let sensitiveWords: [String] = ["管理员", "客服", "系统", "官方", "admin"]

    public static let maxLength = 12

    public static func validate(_ raw: String) -> Result {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return .empty }
        // 按「字符数」(而非 UTF-16)计数,emoji 视为 1 字符
        if trimmed.count > maxLength { return .tooLong(max: maxLength) }
        let lower = trimmed.lowercased()
        for w in sensitiveWords where lower.contains(w.lowercased()) {
            return .containsSensitiveWord
        }
        return .valid(trimmed)
    }
}
