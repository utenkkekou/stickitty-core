import XCTest
@testable import StickittyCore

final class GeohashTests: XCTestCase {

    func testKnownGeohash() {
        // 经典参考点:(57.64911, 10.40744) → u4pruydqqvj(前 6 位 u4pruy)
        let hash = Geohash.encode(latitude: 57.64911, longitude: 10.40744, precision: 11)
        XCTAssertEqual(hash, "u4pruydqqvj")
        XCTAssertEqual(String(hash.prefix(6)), "u4pruy")
    }

    func testPrecision6Length() {
        let hash = Geohash.encode(latitude: 31.2304, longitude: 121.4737) // 上海
        XCTAssertEqual(hash.count, 6, "precision 6")
    }

    func testStableForSameCoordinate() {
        let a = Geohash.encode(latitude: 39.9042, longitude: 116.4074)
        let b = Geohash.encode(latitude: 39.9042, longitude: 116.4074)
        XCTAssertEqual(a, b, "同一坐标输出稳定")
    }

    func testNearbyCoordinatesShareBlock() {
        // precision 6 ≈ 1.2km 网格,几十米内应落同格
        let a = Geohash.encode(latitude: 31.23040, longitude: 121.47370)
        let b = Geohash.encode(latitude: 31.23050, longitude: 121.47380)
        XCTAssertEqual(a, b)
    }

    func testDecodeCenterRoundTrips() {
        let hash = Geohash.encode(latitude: 31.2304, longitude: 121.4737)
        let center = Geohash.decodeCenter(hash)
        XCTAssertNotNil(center)
        // 网格中心应在原点约 ±1km 内
        XCTAssertEqual(center!.latitude, 31.2304, accuracy: 0.02)
        XCTAssertEqual(center!.longitude, 121.4737, accuracy: 0.02)
    }
}
