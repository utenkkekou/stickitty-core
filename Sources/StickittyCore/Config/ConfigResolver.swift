import Foundation

// MARK: - ConfigResolver(远程配置三级兜底 · T2.6)
// 验收:ConfigService 支持远程拉取,拉取失败回退本地缓存,再回退内置默认值,三级兜底。
// 此处为纯解析/选择逻辑;网络与缓存读写在 App 层 RemoteConfigService。

public enum ConfigSource: String, Sendable, Equatable {
    case remote
    case cache
    case builtin
}

public enum ConfigResolver {

    /// 按优先级解析:能成功解码的第一个来源胜出;都失败则内置默认。
    /// - remote / cache 传入可选原始 Data(为空或解码失败即跳过)。
    public static func resolve(remote: Data?, cache: Data?) -> (config: GameConfig, source: ConfigSource) {
        if let remote, let cfg = try? ConfigLoader.decode(from: remote) {
            return (cfg, .remote)
        }
        if let cache, let cfg = try? ConfigLoader.decode(from: cache) {
            return (cfg, .cache)
        }
        return (.default, .builtin)
    }
}
