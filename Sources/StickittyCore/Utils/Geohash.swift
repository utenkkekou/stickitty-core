import Foundation

// MARK: - Geohash
// 街区级隐私定位(tasks.md T1.1)。precision 6 ≈ 1.2km × 0.6km 网格。
// 全项目严禁存储/传输精确经纬度,只保留 geohash(验收全局隐私条目)。

public enum Geohash {

    private static let base32 = Array("0123456789bcdefghjkmnpqrstuvwxyz")

    /// 编码经纬度为 geohash。precision 默认 6。
    public static func encode(latitude: Double, longitude: Double, precision: Int = 6) -> String {
        var latInterval = (-90.0, 90.0)
        var lonInterval = (-180.0, 180.0)
        var hash = ""
        var isEven = true
        var bit = 0
        var ch = 0

        while hash.count < precision {
            if isEven {
                let mid = (lonInterval.0 + lonInterval.1) / 2
                if longitude >= mid {
                    ch |= (1 << (4 - bit))
                    lonInterval.0 = mid
                } else {
                    lonInterval.1 = mid
                }
            } else {
                let mid = (latInterval.0 + latInterval.1) / 2
                if latitude >= mid {
                    ch |= (1 << (4 - bit))
                    latInterval.0 = mid
                } else {
                    latInterval.1 = mid
                }
            }
            isEven.toggle()
            if bit < 4 {
                bit += 1
            } else {
                hash.append(base32[ch])
                bit = 0
                ch = 0
            }
        }
        return hash
    }

    /// 反解为网格中心点(用于「XX 附近」显示,精度到街区)。
    public static func decodeCenter(_ hash: String) -> (latitude: Double, longitude: Double)? {
        guard !hash.isEmpty else { return nil }
        var latInterval = (-90.0, 90.0)
        var lonInterval = (-180.0, 180.0)
        var isEven = true

        for c in hash {
            guard let idx = base32.firstIndex(of: c) else { return nil }
            let cd = Int(idx)
            for i in 0..<5 {
                let mask = 1 << (4 - i)
                if isEven {
                    let mid = (lonInterval.0 + lonInterval.1) / 2
                    if cd & mask != 0 { lonInterval.0 = mid } else { lonInterval.1 = mid }
                } else {
                    let mid = (latInterval.0 + latInterval.1) / 2
                    if cd & mask != 0 { latInterval.0 = mid } else { latInterval.1 = mid }
                }
                isEven.toggle()
            }
        }
        return ((latInterval.0 + latInterval.1) / 2, (lonInterval.0 + lonInterval.1) / 2)
    }
}
