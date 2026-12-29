import XCTest
@testable import StickittyCore

final class DecorationTests: XCTestCase {

    func testCatalogSplitsByScene() {
        XCTAssertTrue(DecorationCatalog.scene(.sanctuary).allSatisfy { $0.scene == .sanctuary })
        XCTAssertTrue(DecorationCatalog.scene(.cafe).allSatisfy { $0.scene == .cafe })
        XCTAssertFalse(DecorationCatalog.scene(.sanctuary).isEmpty)
        XCTAssertFalse(DecorationCatalog.scene(.cafe).isEmpty)
    }

    func testCapturedCatsUnlock() {
        let p = DecorationProgress(capturedCats: 3, totalOrders: 0, hasAnyFullStickerSet: false)
        let unlocked = Set(DecorationUnlock.unlocked(scene: .sanctuary, progress: p).map(\.id))
        XCTAssertTrue(unlocked.contains("cat_bed"))    // ≥1
        XCTAssertTrue(unlocked.contains("scratcher"))  // ≥3
        XCTAssertFalse(unlocked.contains("fish_flag")) // ≥5
    }

    func testFullStickerSetUnlock() {
        let locked = DecorationProgress(capturedCats: 1, totalOrders: 0, hasAnyFullStickerSet: false)
        XCTAssertFalse(DecorationUnlock.isUnlocked(DecorationCatalog.decoration("champion")!, progress: locked))
        let unlocked = DecorationProgress(capturedCats: 1, totalOrders: 0, hasAnyFullStickerSet: true)
        XCTAssertTrue(DecorationUnlock.isUnlocked(DecorationCatalog.decoration("champion")!, progress: unlocked))
    }

    func testCafeOrdersUnlock() {
        let p = DecorationProgress(capturedCats: 0, totalOrders: 15, hasAnyFullStickerSet: false)
        let unlocked = Set(DecorationUnlock.unlocked(scene: .cafe, progress: p).map(\.id))
        XCTAssertTrue(unlocked.contains("shop_sign")) // ≥5
        XCTAssertTrue(unlocked.contains("vase"))      // ≥15
        XCTAssertFalse(unlocked.contains("warm_curtain")) // ≥30
    }

    func testPlacedDecorationClampsCoords() {
        var d = PlacedDecoration(decorationId: "cat_bed", scene: .sanctuary, x: 1.5, y: -0.3)
        XCTAssertEqual(d.x, 1.0)
        XCTAssertEqual(d.y, 0.0)
        d.move(toX: 0.4, y: 2.0)
        XCTAssertEqual(d.x, 0.4, accuracy: 1e-9)
        XCTAssertEqual(d.y, 1.0)
    }

    func testPlacedDecorationCodableRoundTrip() throws {
        let items = [
            PlacedDecoration(decorationId: "cat_bed", scene: .sanctuary, x: 0.2, y: 0.8, scale: 1.25, rotation: 30),
            PlacedDecoration(decorationId: "vase", scene: .cafe, x: 0.5, y: 0.5)
        ]
        let data = try JSONEncoder().encode(items)
        let decoded = try JSONDecoder().decode([PlacedDecoration].self, from: data)
        XCTAssertEqual(decoded, items)
    }

    func testPlacedDecorationTransformsClampAndRotate() {
        var item = PlacedDecoration(decorationId: "cat_bed", scene: .sanctuary, x: 0.5, y: 0.5)
        item.resize(to: 4)
        XCTAssertEqual(item.scale, 1.65)
        item.resize(to: 0.2)
        XCTAssertEqual(item.scale, 0.65)
        item.rotate(by: 375)
        XCTAssertEqual(item.rotation, 15)
    }

    func testPlacedDecorationDecodesLegacyPositionOnlyPayload() throws {
        let id = UUID()
        let data = Data("""
        {"id":"\(id.uuidString)","decorationId":"cat_bed","scene":"sanctuary","x":0.25,"y":0.75}
        """.utf8)
        let decoded = try JSONDecoder().decode(PlacedDecoration.self, from: data)
        XCTAssertEqual(decoded.scale, 1)
        XCTAssertEqual(decoded.rotation, 0)
    }
}
