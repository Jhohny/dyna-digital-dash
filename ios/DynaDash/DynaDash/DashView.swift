import SwiftUI

struct DashView: View {
    @EnvironmentObject var ble: BLEManager
    @EnvironmentObject var logger: DashLogger
    @EnvironmentObject var location: LocationProvider

    @AppStorage("useMph") private var useMph = false
    @AppStorage("simulate") private var simulate = false
    @State private var confirmReset = false

    // Tweak to taste. Redline for the TC88 is around 5500 rpm.
    private let rpmMax = 6000.0
    private let rpmWarn = 4800.0      // bar turns yellow from here
    private let rpmRedline = 5500.0   // bar and number turn red and blink from here

    private var distFactor: Double { useMph ? 0.621371 : 1.0 }
    private var speedUnit: String { useMph ? "mph" : "km/h" }
    private var distUnit: String { useMph ? "mi" : "km" }

    var body: some View {
        // Re-evaluated every second so "no data" shows up even when packets stop.
        TimelineView(.periodic(from: .now, by: 1)) { ctx in
            let live = (ble.isSimulating || ble.status == .connected)
                && (ble.lastPacket.map { ctx.date.timeIntervalSince($0) < 2 } ?? false)
            content(live: live)
        }
        .onAppear {
            UIApplication.shared.isIdleTimerDisabled = true
            if simulate { ble.setSimulating(true) }
        }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
        .confirmationDialog("Reset trip to zero?", isPresented: $confirmReset, titleVisibility: .visible) {
            Button("Reset trip", role: .destructive) { ble.resetTrip() }
            Button("Cancel", role: .cancel) {}
        }
    }

    private func content(live: Bool) -> some View {
        let t = ble.telemetry
        return ZStack {
            Color.black.ignoresSafeArea()
            VStack(spacing: 14) {
                statusLine(live: live, demo: t.demo)

                Spacer(minLength: 0)

                VStack(spacing: 0) {
                    Text(live ? String(format: "%.0f", t.speedKmh * distFactor) : "--")
                        .font(.system(size: 150, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .minimumScaleFactor(0.4)
                        .lineLimit(1)
                    Text(speedUnit).font(.title3).foregroundColor(.gray)
                }

                rpmBlock(rpm: live ? Double(t.rpm) : 0, live: live)

                indicators(t, live: live)

                Spacer(minLength: 0)

                HStack(spacing: 28) {
                    readout("ODO", live ? Double(t.odoMeters) / 1000 * distFactor : nil, distUnit, "%.1f")
                    readout("TRIP", live ? Double(t.tripMeters) / 1000 * distFactor : nil, distUnit, "%.1f")
                }

                controls(live: live)
            }
            .padding()
        }
        .foregroundColor(.white)
    }

    // MARK: - Pieces

    private func statusLine(live: Bool, demo: Bool) -> some View {
        HStack {
            Circle().fill(live ? Color.green : Color.red).frame(width: 10, height: 10)
            if ble.isSimulating {
                Text("Simulated data on this phone").font(.footnote.bold()).foregroundColor(.yellow)
            } else {
                Text(live ? "Connected" : (ble.status == .connected ? "No data" : ble.status.rawValue))
                    .font(.footnote).foregroundColor(.gray)
                if demo && live {
                    Text("DEMO DATA").font(.footnote.bold()).foregroundColor(.yellow)
                }
            }
            Spacer()
            if logger.isLogging {
                Text("\(logger.rowCount) rows").font(.footnote).foregroundColor(.gray)
            }
        }
    }

    private func rpmColor(_ rpm: Double) -> Color {
        if rpm >= rpmRedline { return .red }
        if rpm >= rpmWarn { return .yellow }
        return .green
    }

    /// Big rpm number plus bar. Green normally, yellow approaching redline,
    /// red and blinking at redline.
    private func rpmBlock(rpm: Double, live: Bool) -> some View {
        let atRedline = live && rpm >= rpmRedline
        let color = live ? rpmColor(rpm) : Color.gray
        return TimelineView(.periodic(from: .now, by: atRedline ? 0.15 : 1)) { ctx in
            let on = !atRedline || Int(ctx.date.timeIntervalSinceReferenceDate / 0.15) % 2 == 0
            VStack(spacing: 8) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(live ? String(format: "%.0f", rpm) : "--")
                        .font(.system(size: 84, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundColor(color)
                    Text("RPM").font(.title3).foregroundColor(.gray)
                }
                GeometryReader { geo in
                    let frac = min(max(rpm / rpmMax, 0), 1)
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 8).fill(Color.white.opacity(0.12))
                        RoundedRectangle(cornerRadius: 8)
                            .fill(color)
                            .frame(width: geo.size.width * frac)
                        // warn and redline ticks
                        Rectangle().fill(Color.yellow.opacity(0.7)).frame(width: 2)
                            .offset(x: geo.size.width * rpmWarn / rpmMax)
                        Rectangle().fill(Color.red.opacity(0.9)).frame(width: 2)
                            .offset(x: geo.size.width * rpmRedline / rpmMax)
                    }
                }
                .frame(height: 32)
            }
            .opacity(on ? 1 : 0.3)
        }
    }

    private func indicators(_ t: Telemetry, live: Bool) -> some View {
        HStack(spacing: 8) {
            badge("◀", on: live && t.left, color: .green)
            badge("HIGH", on: live && t.highBeam, color: .blue)
            badge("N", on: live && t.neutral, color: .green)
            badge("OIL", on: live && t.oilLow, color: .red)
            badge("CEL", on: live && t.checkEngine, color: .orange)
            badge("▶", on: live && t.right, color: .green)
        }
    }

    private func badge(_ text: String, on: Bool, color: Color) -> some View {
        Text(text)
            .font(.system(size: 20, weight: .bold, design: .rounded))
            .frame(maxWidth: .infinity, minHeight: 44)
            .background(RoundedRectangle(cornerRadius: 8).fill(on ? color : Color.white.opacity(0.08)))
            .foregroundColor(on ? .black : Color.white.opacity(0.35))
    }

    private func readout(_ label: String, _ value: Double?, _ unit: String, _ fmt: String) -> some View {
        VStack(spacing: 2) {
            Text(label).font(.caption).foregroundColor(.gray)
            Text(value.map { String(format: fmt, $0) } ?? "--")
                .font(.system(size: 28, weight: .semibold, design: .rounded)).monospacedDigit()
            Text(unit).font(.caption2).foregroundColor(.gray)
        }
        .frame(maxWidth: .infinity)
    }

    private func controls(live: Bool) -> some View {
        HStack(spacing: 12) {
            Button(logger.isLogging ? "Stop log" : "Start log") {
                if logger.isLogging {
                    logger.stop()
                    location.stop()
                } else {
                    location.start()
                    logger.start()
                }
            }
            .buttonStyle(.borderedProminent)
            .tint(logger.isLogging ? .red : .green)

            Button("Reset trip") { confirmReset = true }
                .buttonStyle(.bordered)
                .disabled(!live)

            Button(useMph ? "mph" : "km/h") { useMph.toggle() }
                .buttonStyle(.bordered)

            Button("Sim") {
                simulate.toggle()
                ble.setSimulating(simulate)
            }
            .buttonStyle(.bordered)
            .tint(ble.isSimulating ? .yellow : nil)
        }
    }
}

struct DashView_Previews: PreviewProvider {
    static var previews: some View {
        let ble = BLEManager()
        ble.setSimulating(true)
        return DashView()
            .environmentObject(ble)
            .environmentObject(DashLogger())
            .environmentObject(LocationProvider())
    }
}
