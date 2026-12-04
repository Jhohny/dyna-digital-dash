import CoreBluetooth
import Foundation

/// Scans for the DynaDash ESP32, connects, subscribes to telemetry notifications,
/// and reconnects automatically when the link drops.
final class BLEManager: NSObject, ObservableObject {
    enum Status: String {
        case starting = "Starting Bluetooth…"
        case off = "Bluetooth is off"
        case unauthorized = "Bluetooth permission denied (Settings > DynaDash)"
        case unsupported = "Bluetooth not supported"
        case scanning = "Searching for DynaDash…"
        case connecting = "Connecting…"
        case reconnecting = "Link lost, reconnecting…"
        case connected = "Connected"
    }

    static let serviceUUID = CBUUID(string: "7D2A0001-5C1B-4F1E-9A3B-D1A5B0A0D001")
    static let telemetryUUID = CBUUID(string: "7D2A0002-5C1B-4F1E-9A3B-D1A5B0A0D001")
    static let controlUUID = CBUUID(string: "7D2A0003-5C1B-4F1E-9A3B-D1A5B0A0D001")

    @Published private(set) var status: Status = .starting
    @Published private(set) var telemetry = Telemetry()
    @Published private(set) var lastPacket: Date?
    @Published private(set) var isSimulating = false

    private var simTimer: Timer?
    private var simStart = Date()
    private var simOdoMeters = 12_345.0
    private var simTripMeters = 0.0

    /// Called on the main queue for every decoded packet.
    var onPacket: ((Telemetry) -> Void)?

    private var central: CBCentralManager!
    private var peripheral: CBPeripheral?
    private var control: CBCharacteristic?

    override init() {
        super.init()
        central = CBCentralManager(delegate: self, queue: .main)
    }

    /// Turns the built-in fake ride on or off. While on, real packets are ignored.
    /// Same 90 s loop as the firmware's demo mode, so the screen can be tried without the ESP32.
    func setSimulating(_ on: Bool) {
        guard on != isSimulating else { return }
        isSimulating = on
        simTimer?.invalidate()
        simTimer = nil
        if on {
            simStart = Date()
            simOdoMeters = 12_345
            simTripMeters = 0
            let timer = Timer(timeInterval: 0.1, repeats: true) { [weak self] _ in self?.simTick() }
            RunLoop.main.add(timer, forMode: .common)
            simTimer = timer
        } else {
            telemetry = Telemetry()
            lastPacket = nil
        }
    }

    private func simTick() {
        let now = Date()
        let t = now.timeIntervalSince(simStart).truncatingRemainder(dividingBy: 90)

        var speed = 0.0
        if t < 8 { speed = 0 }
        else if t < 35 { speed = (t - 8) / 27 * 90 }
        else if t < 60 { speed = 90 - (t - 35) * 0.4 }
        else if t < 80 { speed = 80 * (80 - t) / 20 }

        var p = Telemetry()
        p.demo = true
        p.speedKmh = speed
        p.rpm = Int(speed < 1 ? 900 : 1300 + speed * 42)
        p.neutral = speed < 1
        p.left = t.truncatingRemainder(dividingBy: 20) > 14 && t.truncatingRemainder(dividingBy: 1) < 0.5
        p.right = t.truncatingRemainder(dividingBy: 40) > 30 && t.truncatingRemainder(dividingBy: 1) < 0.5
        p.highBeam = t > 40 && t < 55

        let step = speed / 3.6 * 0.1
        simOdoMeters += step
        simTripMeters += step
        p.odoMeters = UInt32(simOdoMeters)
        p.tripMeters = UInt32(simTripMeters)
        p.espUptimeMs = UInt32(now.timeIntervalSince(simStart) * 1000)

        telemetry = p
        lastPacket = now
        onPacket?(p)
    }

    /// Sends the "reset trip" command to the ESP32.
    func resetTrip() {
        if isSimulating { simTripMeters = 0; return }
        guard let p = peripheral, let c = control else { return }
        p.writeValue(Data([0x01]), for: c, type: .withResponse)
    }

    private func startScan() {
        status = .scanning
        central.scanForPeripherals(withServices: [Self.serviceUUID], options: nil)
    }
}

extension BLEManager: CBCentralManagerDelegate {
    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        switch central.state {
        case .poweredOn:
            if let p = peripheral {
                status = .reconnecting
                central.connect(p, options: nil)
            } else {
                startScan()
            }
        case .poweredOff: status = .off
        case .unauthorized: status = .unauthorized
        case .unsupported: status = .unsupported
        default: status = .starting
        }
    }

    func centralManager(_ central: CBCentralManager, didDiscover peripheral: CBPeripheral,
                        advertisementData: [String: Any], rssi RSSI: NSNumber) {
        central.stopScan()
        self.peripheral = peripheral
        peripheral.delegate = self
        status = .connecting
        central.connect(peripheral, options: nil)
    }

    func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        peripheral.discoverServices([Self.serviceUUID])
    }

    func centralManager(_ central: CBCentralManager, didFailToConnect peripheral: CBPeripheral,
                        error: Error?) {
        status = .reconnecting
        central.connect(peripheral, options: nil)
    }

    func centralManager(_ central: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral,
                        error: Error?) {
        control = nil
        status = .reconnecting
        // A pending connect has no timeout: iOS completes it as soon as the ESP32 is back in range.
        central.connect(peripheral, options: nil)
    }
}

extension BLEManager: CBPeripheralDelegate {
    func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        guard let service = peripheral.services?.first(where: { $0.uuid == Self.serviceUUID }) else { return }
        peripheral.discoverCharacteristics([Self.telemetryUUID, Self.controlUUID], for: service)
    }

    func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService,
                    error: Error?) {
        for c in service.characteristics ?? [] {
            if c.uuid == Self.telemetryUUID {
                peripheral.setNotifyValue(true, for: c)
            } else if c.uuid == Self.controlUUID {
                control = c
            }
        }
        status = .connected
    }

    func peripheral(_ peripheral: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic,
                    error: Error?) {
        guard !isSimulating,
              characteristic.uuid == Self.telemetryUUID,
              let data = characteristic.value,
              let t = Telemetry(data: data) else { return }
        telemetry = t
        lastPacket = Date()
        onPacket?(t)
    }
}
