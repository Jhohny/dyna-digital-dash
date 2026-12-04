import SwiftUI

struct DashView: View {
    @EnvironmentObject var ble: BLEManager
    @EnvironmentObject var logger: DashLogger
    @EnvironmentObject var location: LocationProvider

    @AppStorage("useMph") private var useMph = false
    @AppStorage("simulate") private var simulate = false
    @AppStorage("daylight") private var daylight = false
    @State private var showSettings = false

    // Tweak to taste. Redline for the TC88 is around 5500 rpm.
    private let rpmWarn = 4800.0      // arc and needle turn yellow from here
    private let rpmRedline = 5500.0   // turn red and blink from here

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
        .sheet(isPresented: $showSettings) {
            SettingsSheet(linked: ble.isSimulating || ble.status == .connected)
        }
    }

    private func content(live: Bool) -> some View {
        let t = ble.telemetry
        return ZStack {
            Color.black.ignoresSafeArea()
            VStack(spacing: 12) {
                statusLine(live: live, demo: t.demo)

                Spacer(minLength: 0)

                TachGauge(rpm: Double(t.rpm),
                          live: live,
                          speedText: live ? String(format: "%.0f", t.speedKmh * distFactor) : "--",
                          speedUnit: speedUnit,
                          rpmWarn: rpmWarn,
                          rpmRedline: rpmRedline,
                          daylight: daylight)
                    .frame(maxWidth: 460)

                indicators(t, live: live)

                Spacer(minLength: 0)

                HStack(spacing: 28) {
                    readout("ODO", live ? Double(t.odoMeters) / 1000 * distFactor : nil, distUnit, "%.1f")
                    readout("TRIP", live ? Double(t.tripMeters) / 1000 * distFactor : nil, distUnit, "%.1f")
                }

                Spacer(minLength: 0)

                drawerHandle
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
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
                Text("REC \(logger.rowCount)").font(.footnote.bold()).foregroundColor(.red)
            }
            Button {
                showSettings = true
            } label: {
                Image(systemName: "gearshape.fill").font(.title3)
            }
            .foregroundColor(.gray)
            .padding(.leading, 8)
        }
    }

    private enum LampIcon {
        case symbol(String)
        case letter(String)
    }

    private func indicators(_ t: Telemetry, live: Bool) -> some View {
        HStack(spacing: 8) {
            lamp(.symbol("arrowtriangle.left.fill"), on: live && t.left, color: .green)
            lamp(.symbol("headlight.high.beam.fill"), on: live && t.highBeam, color: .blue)
            lamp(.letter("N"), on: live && t.neutral, color: .green)
            lamp(.symbol("oilcan.fill"), on: live && t.oilLow, color: .red)
            lamp(.symbol("engine.combustion.fill"), on: live && t.checkEngine, color: .orange)
            lamp(.symbol("arrowtriangle.right.fill"), on: live && t.right, color: .green)
        }
    }

    private func lamp(_ icon: LampIcon, on: Bool, color: Color) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 10)
                .fill(on ? color.opacity(0.22) : Color.white.opacity(0.06))
            RoundedRectangle(cornerRadius: 10)
                .stroke(on ? color : Color.white.opacity(0.10), lineWidth: 1.5)
            lampIcon(icon)
                .foregroundColor(on ? color : Color.white.opacity(0.28))
        }
        .frame(maxWidth: .infinity, minHeight: 46, maxHeight: 46)
    }

    @ViewBuilder
    private func lampIcon(_ icon: LampIcon) -> some View {
        switch icon {
        case .symbol(let name):
            Image(systemName: name).font(.system(size: 22, weight: .bold))
        case .letter(let text):
            Text(text).font(.system(size: 22, weight: .bold, design: .rounded))
        }
    }

    private func readout(_ label: String, _ value: Double?, _ unit: String, _ fmt: String) -> some View {
        VStack(spacing: 2) {
            Text(label).font(.caption).foregroundColor(.gray)
            Text(value.map { String(format: fmt, $0) } ?? "--")
                .font(.system(size: 38, weight: .bold, design: .rounded)).monospacedDigit()
            Text(unit).font(.caption2).foregroundColor(.gray)
        }
        .frame(maxWidth: .infinity)
    }

    private var drawerHandle: some View {
        VStack(spacing: 6) {
            Capsule().fill(Color.white.opacity(0.3)).frame(width: 56, height: 5)
            Text("Swipe up for log, units and settings")
                .font(.caption2).foregroundColor(.gray)
        }
        .frame(maxWidth: .infinity, minHeight: 44)
        .contentShape(Rectangle())
        .onTapGesture { showSettings = true }
        .gesture(
            DragGesture(minimumDistance: 20).onEnded { value in
                if value.translation.height < -30 { showSettings = true }
            }
        )
    }
}

/// Everything that is not needed while riding: logging, trip reset, units, daylight mode, simulation.
struct SettingsSheet: View {
    let linked: Bool

    @EnvironmentObject var ble: BLEManager
    @EnvironmentObject var logger: DashLogger
    @EnvironmentObject var location: LocationProvider
    @Environment(\.dismiss) private var dismiss

    @AppStorage("useMph") private var useMph = false
    @AppStorage("simulate") private var simulate = false
    @AppStorage("daylight") private var daylight = false
    @State private var confirmReset = false

    var body: some View {
        NavigationView {
            List {
                Section("Display") {
                    Toggle("Daylight mode", isOn: $daylight)
                    Picker("Units", selection: $useMph) {
                        Text("km/h").tag(false)
                        Text("mph").tag(true)
                    }
                    .pickerStyle(.segmented)
                }

                Section("Ride log") {
                    Button(logger.isLogging ? "Stop logging" : "Start logging") {
                        if logger.isLogging {
                            logger.stop()
                            location.stop()
                        } else {
                            location.start()
                            logger.start()
                        }
                    }
                    .foregroundColor(logger.isLogging ? .red : .green)
                    if logger.isLogging, let file = logger.currentFile {
                        Text("\(file), \(logger.rowCount) rows")
                            .font(.footnote).foregroundColor(.secondary)
                    }
                }

                Section("Trip") {
                    Button("Reset trip", role: .destructive) { confirmReset = true }
                        .disabled(!linked)
                }

                Section("Testing") {
                    Toggle("Simulated data", isOn: Binding(
                        get: { simulate },
                        set: { newValue in
                            simulate = newValue
                            ble.setSimulating(newValue)
                        }
                    ))
                }
            }
            .navigationTitle("Settings")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
            .confirmationDialog("Reset trip to zero?", isPresented: $confirmReset,
                                titleVisibility: .visible) {
                Button("Reset trip", role: .destructive) { ble.resetTrip() }
                Button("Cancel", role: .cancel) {}
            }
        }
        .presentationDetents([.medium, .large])
        .preferredColorScheme(.dark)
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
