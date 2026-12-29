import XCTest
@testable import StickittyCore

final class MemoryComposerTests: XCTestCase {

    // 验收 T3.3:抽样 50 条输出与输入数据 100% 一致(次数/天数/道具名无错)。
    func testLinesMatchInputExactly() {
        for i in 0..<50 {
            let stats = MemoryStats(
                name: "喵\(i)",
                meetCount: i + 1,
                daysKnown: i * 3,
                stickerCount: (i % 6) + 1,
                affinityLevel: (i % 6) + 1,
                favoriteItem: i % 2 == 0 ? "罐头" : "火腿肠",
                petCount: i * 2
            )
            let lines = MemoryComposer.lines(for: stats)
            // 每个数字/名字/道具都能在对应文案中找到,且不含错误数字
            XCTAssertTrue(lines.contains { $0.contains("认识 \(stats.daysKnown) 天") })
            XCTAssertTrue(lines.contains { $0.contains("遇见 \(stats.name) \(stats.meetCount) 次") })
            XCTAssertTrue(lines.contains { $0.contains("上次扔的\(stats.favoriteItem!)") })
            XCTAssertTrue(lines.contains { $0.contains("\(stats.stickerCount) 张贴纸") })
            if stats.petCount > 0 {
                XCTAssertTrue(lines.contains { $0.contains("摸过 \(stats.name) \(stats.petCount) 次") })
            }
            XCTAssertTrue(lines.contains { $0.contains("Lv.\(stats.affinityLevel)") })
        }
    }

    func testSkipsMissingData() {
        let stats = MemoryStats(name: "团子", meetCount: 1, daysKnown: 0, stickerCount: 0, affinityLevel: 1, favoriteItem: nil, petCount: 0)
        let lines = MemoryComposer.lines(for: stats)
        XCTAssertFalse(lines.contains { $0.contains("上次扔的") }, "无道具不生成该条")
        XCTAssertFalse(lines.contains { $0.contains("张贴纸") }, "0 贴纸不生成该条")
        XCTAssertFalse(lines.contains { $0.contains("摸过") }, "0 抚摸不生成该条")
    }

    func testPickIsDeterministic() {
        let stats = MemoryStats(name: "饭团", meetCount: 3, daysKnown: 10, stickerCount: 2, affinityLevel: 3)
        XCTAssertEqual(MemoryComposer.pick(for: stats, seed: 42), MemoryComposer.pick(for: stats, seed: 42))
    }
}

final class ConfigResolverTests: XCTestCase {

    private var remoteJSON: Data {
        Data("""
        { "capture": { "baseCatchRate": 0.9 } }
        """.utf8)
    }
    private var cacheJSON: Data {
        Data("""
        { "capture": { "baseCatchRate": 0.5 } }
        """.utf8)
    }

    func testPrefersRemote() {
        let (cfg, source) = ConfigResolver.resolve(remote: remoteJSON, cache: cacheJSON)
        XCTAssertEqual(source, .remote)
        XCTAssertEqual(cfg.capture.baseCatchRate, 0.9, accuracy: 1e-9)
    }

    func testFallsBackToCacheWhenRemoteMissing() {
        let (cfg, source) = ConfigResolver.resolve(remote: nil, cache: cacheJSON)
        XCTAssertEqual(source, .cache)
        XCTAssertEqual(cfg.capture.baseCatchRate, 0.5, accuracy: 1e-9)
    }

    func testFallsBackToCacheWhenRemoteGarbage() {
        let (_, source) = ConfigResolver.resolve(remote: Data("not json".utf8), cache: cacheJSON)
        XCTAssertEqual(source, .cache)
    }

    func testFallsBackToBuiltinWhenAllMissing() {
        let (cfg, source) = ConfigResolver.resolve(remote: nil, cache: nil)
        XCTAssertEqual(source, .builtin)
        XCTAssertEqual(cfg, GameConfig.default)
    }
}

// T3.5:甜点链只通过配置表新增,合成/订单核心代码不变。
final class DessertChainConfigTests: XCTestCase {
    func testDessertChainRunsThroughSameEngine() {
        let chains = MergeChainCatalog.mvp + [MergeChainCatalog.dessert]
        var board = MergeCafeBoard(size: 6, generatorIndex: 0, energy: 10, now: Date(timeIntervalSince1970: 1))
        board.cells[1] = MergeCafeItem(chainId: "dessert", level: 1)
        board.cells[2] = MergeCafeItem(chainId: "dessert", level: 1)
        XCTAssertEqual(board.merge(from: 1, to: 2, chains: chains), .merged(newLevel: 2))
        // 与旧链不可跨链合成
        board.cells[3] = MergeCafeItem(chainId: "fish", level: 2)
        XCTAssertEqual(board.merge(from: 2, to: 3, chains: chains), .invalid)
    }
}
