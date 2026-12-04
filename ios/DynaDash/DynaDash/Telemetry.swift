import Foundation

/// One decoded BLE packet. Layout: docs/ble-protocol.md (18 bytes, little-endian).
struct Telemetry: Equatable {
    var speedKmh: Double = 0
    var rpm: Int = 0
    var left = false
    var right = false
    var highBeam = false
    var neutral = false
    var oilLow = false
    var checkEngine = false
    var security = false
    var demo = false
    var odoMeters: UInt32 = 0
    var tripMeters: UInt32 = 0
    var espUptimeMs: UInt32 = 0

    static let packetSize = 18

    init() {}

    init?(data: Data) {
        let b = [UInt8](data)
        guard b.count >= Telemetry.packetSize, b[0] == 1 else { return nil }

        func u16(_ i: Int) -> UInt16 { UInt16(b[i]) | UInt16(b[i + 1]) << 8 }
        func u32(_ i: Int) -> UInt32 {
            UInt32(b[i]) | UInt32(b[i + 1]) << 8 | UInt32(b[i + 2]) << 16 | UInt32(b[i + 3]) << 24
        }

        let flags = b[1]
        left = flags & (1 << 0) != 0
        right = flags & (1 << 1) != 0
        highBeam = flags & (1 << 2) != 0
        neutral = flags & (1 << 3) != 0
        oilLow = flags & (1 << 4) != 0
        checkEngine = flags & (1 << 5) != 0
        security = flags & (1 << 6) != 0
        demo = flags & (1 << 7) != 0
        speedKmh = Double(u16(2)) / 10.0
        rpm = Int(u16(4))
        odoMeters = u32(6)
        tripMeters = u32(10)
        espUptimeMs = u32(14)
    }
}
