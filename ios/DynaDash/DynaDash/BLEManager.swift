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

    /// Called on the main queue for every decoded packet.
    var onPacket: ((Telemetry) -> Void)?

    private var central: CBCentralManager!
    private var peripheral: CBPeripheral?
    private var control: CBCharacteristic?

    override init() {
        super.init()
        central = CBCentralManager(delegate: self, queue: .main)
    }

    /// Sends the "reset trip" command to the ESP32.
    func resetTrip() {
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
        guard characteristic.uuid == Self.telemetryUUID,
              let data = characteristic.value,
              let t = Telemetry(data: data) else { return }
        telemetry = t
        lastPacket = Date()
        onPacket?(t)
    }
}
