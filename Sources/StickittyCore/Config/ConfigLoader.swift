import Foundation

// MARK: - ConfigLoader
// 纯解析层。三级兜底(tasks.md T2.6 的雏形):
//   传入数据(远程/本地文件) → 解析失败 → 内置默认值。
// App 层的 ConfigService 会包裹它并接入 Bundle / 远程拉取。

public enum ConfigLoader {

    /// 从原始 JSON Data 解析,失败回退默认配置(不抛错)。
    public static func load(from data: Data) -> GameConfig {
        (try? JSONDecoder().decode(GameConfig.self, from: data)) ?? .default
    }

    /// 尝试解析,解析错误会抛出(用于诊断 / 单元测试)。
    public static func decode(from data: Data) throws -> GameConfig {
        try JSONDecoder().decode(GameConfig.self, from: data)
    }

    /// 读取 StickittyCore 资源包内自带的 GameConfig.json(内置默认副本)。
    public static func bundled() -> GameConfig {
        guard let url = Bundle.module.url(forResource: "GameConfig", withExtension: "json"),
              let data = try? Data(contentsOf: url) else {
            return .default
        }
        return load(from: data)
    }
}
