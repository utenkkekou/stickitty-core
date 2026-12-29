import Foundation

// MARK: - ColorProfile
// 8 款花色标签(tasks.md 1.3 / T1.4 占位贴纸匹配)。
// 图像主色调分析在 App 层(需像素),这里定义枚举与基于简单特征的分类兜底逻辑。

public enum ColorProfile: String, Codable, Sendable, CaseIterable {
    case orange
    case black
    case white
    case cow      // 奶牛(黑白)
    case calico   // 三花
    case tabby    // 狸花/虎斑
    case gray
    case siamese  // 暹罗

    public var displayName: String {
        switch self {
        case .orange:  return "橘猫"
        case .black:   return "黑猫"
        case .white:   return "白猫"
        case .cow:     return "奶牛猫"
        case .calico:  return "三花猫"
        case .tabby:   return "狸花猫"
        case .gray:    return "灰猫"
        case .siamese: return "暹罗猫"
        }
    }
}

/// 主色调特征(App 层从裁剪图统计后填入),用于映射占位贴纸。
public struct ColorFeatures: Sendable, Equatable {
    public var averageHue: Double        // 0..1
    public var averageSaturation: Double // 0..1
    public var averageBrightness: Double // 0..1
    public var darkRatio: Double         // 暗像素占比 0..1
    public var lightRatio: Double        // 亮像素占比 0..1

    public init(averageHue: Double, averageSaturation: Double, averageBrightness: Double, darkRatio: Double, lightRatio: Double) {
        self.averageHue = averageHue
        self.averageSaturation = averageSaturation
        self.averageBrightness = averageBrightness
        self.darkRatio = darkRatio
        self.lightRatio = lightRatio
    }
}

public enum ColorProfileClassifier {

    /// 基于粗特征映射到 8 款花色的兜底分类器(≥80% 目标由真机测试集校准)。
    public static func classify(_ f: ColorFeatures) -> ColorProfile {
        // 明显偏暗且低饱和 → 黑
        if f.averageBrightness < 0.22 && f.darkRatio > 0.5 { return .black }
        // 明显偏亮且低饱和 → 白
        if f.averageBrightness > 0.78 && f.averageSaturation < 0.15 { return .white }
        // 高对比黑白共存 → 奶牛
        if f.darkRatio > 0.3 && f.lightRatio > 0.3 && f.averageSaturation < 0.25 { return .cow }
        // 橙色系高饱和 → 橘 / 三花(暖色 hue 0.02–0.12)
        if f.averageHue >= 0.02 && f.averageHue <= 0.12 && f.averageSaturation > 0.35 {
            // 三花通常有更高暗块比(黑斑),否则视为橘
            return f.darkRatio > 0.25 ? .calico : .orange
        }
        // 暹罗:整体偏亮但耳/脸暗、低饱和偏冷
        if f.averageBrightness > 0.55 && f.darkRatio > 0.15 && f.averageSaturation < 0.2 { return .siamese }
        // 中等亮度低饱和 → 灰
        if f.averageSaturation < 0.18 { return .gray }
        // 其余暖棕条纹 → 狸花
        return .tabby
    }
}
