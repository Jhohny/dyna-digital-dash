import CoreLocation
import Foundation

/// Phone GPS, used only to add position/speed to the log (handy for calibrating the speed sensor).
final class LocationProvider: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published private(set) var last: CLLocation?
    private let manager = CLLocationManager()

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
        manager.activityType = .automotiveNavigation
        manager.pausesLocationUpdatesAutomatically = false
    }

    func start() {
        manager.requestWhenInUseAuthorization()
        manager.allowsBackgroundLocationUpdates = true
        manager.showsBackgroundLocationIndicator = true
        manager.startUpdatingLocation()
    }

    func stop() {
        manager.stopUpdatingLocation()
        last = nil
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        last = locations.last
    }
}

/// Appends one CSV row every `interval` seconds while logging is on.
/// Files live in Documents/logs and show up in the Files app (On My iPhone > DynaDash).
final class DashLogger: ObservableObject {
    @Published private(set) var isLogging = false
    @Published private(set) var currentFile: String?
    @Published private(set) var rowCount = 0

    private let interval: TimeInterval = 0.5
    private let queue = DispatchQueue(label: "dashlogger")
    private var handle: FileHandle?
    private var lastWrite = Date.distantPast
    private let iso: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return f
    }()

    private static let header =
        "iso_time,speed_kmh,rpm,left,right,high_beam,neutral,oil_low,check_engine,security,"
        + "odo_m,trip_m,esp_uptime_ms,gps_lat,gps_lon,gps_speed_kmh,gps_accuracy_m,demo\n"

    func start() {
        guard !isLogging else { return }
        do {
            let docs = try FileManager.default.url(for: .documentDirectory, in: .userDomainMask,
                                                   appropriateFor: nil, create: true)
            let dir = docs.appendingPathComponent("logs", isDirectory: true)
            try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)

            let stamp = DateFormatter()
            stamp.dateFormat = "yyyyMMdd-HHmmss"
            let name = "dash-\(stamp.string(from: Date())).csv"
            let url = dir.appendingPathComponent(name)
            FileManager.default.createFile(atPath: url.path, contents: Self.header.data(using: .utf8))
            handle = try FileHandle(forWritingTo: url)
            handle?.seekToEndOfFile()

            currentFile = name
            rowCount = 0
            lastWrite = .distantPast
            isLogging = true
        } catch {
            currentFile = "Error: \(error.localizedDescription)"
        }
    }

    func stop() {
        guard isLogging else { return }
        isLogging = false
        let h = handle
        handle = nil
        queue.async {
            try? h?.synchronize()
            try? h?.close()
        }
    }

    /// Call for every packet; rows are throttled to `interval`.
    func log(_ t: Telemetry, location: CLLocation?) {
        guard isLogging, let h = handle else { return }
        let now = Date()
        guard now.timeIntervalSince(lastWrite) >= interval else { return }
        lastWrite = now

        var gps = ",,,"
        if let l = location {
            let kmh = l.speed >= 0 ? l.speed * 3.6 : -1
            gps = String(format: "%.6f,%.6f,%.1f,%.0f", l.coordinate.latitude,
                         l.coordinate.longitude, kmh, l.horizontalAccuracy)
        }
        func bit(_ v: Bool) -> String { v ? "1" : "0" }
        // Built as an array and joined: long "+" chains can make the Swift type checker give up.
        let fields: [String] = [
            iso.string(from: now),
            String(format: "%.1f", t.speedKmh),
            String(t.rpm),
            bit(t.left), bit(t.right), bit(t.highBeam), bit(t.neutral),
            bit(t.oilLow), bit(t.checkEngine), bit(t.security),
            String(t.odoMeters), String(t.tripMeters), String(t.espUptimeMs),
            gps,
            bit(t.demo),
        ]
        let row = fields.joined(separator: ",") + "\n"

        rowCount += 1
        let flush = rowCount % 20 == 0
        queue.async {
            if let data = row.data(using: .utf8) { try? h.write(contentsOf: data) }
            if flush { try? h.synchronize() }
        }
    }
}
