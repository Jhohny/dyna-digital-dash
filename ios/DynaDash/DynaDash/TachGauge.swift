import SwiftUI

/// Round tachometer: a dotted arc with a needle, rpm number and speed in the open bottom part.
/// Dots are amber, turn yellow approaching redline and red at redline (the lit part blinks at redline).
struct TachGauge: View {
    let rpm: Double
    let live: Bool
    let speedText: String
    let speedUnit: String
    let rpmWarn: Double
    let rpmRedline: Double
    var daylight: Bool = false   // white speed, bigger dots, brighter unlit dots

    private let maxRPM = 7000.0
    private let startAngle = 150.0   // degrees, clockwise from 3 o'clock: 150 = about 8 o'clock
    private let sweep = 240.0        // ends at about 4 o'clock

    private let amber = Color(red: 1.0, green: 0.58, blue: 0.08)
    private let yellow = Color(red: 1.0, green: 0.86, blue: 0.15)

    private func angle(for value: Double) -> Double {
        startAngle + sweep * min(max(value / maxRPM, 0), 1)
    }

    private func zoneColor(_ value: Double) -> Color {
        if value >= rpmRedline { return .red }
        if value >= rpmWarn { return yellow }
        return amber
    }

    private func point(_ c: CGPoint, _ radius: CGFloat, _ degrees: Double) -> CGPoint {
        let a = degrees * .pi / 180
        return CGPoint(x: c.x + radius * CGFloat(cos(a)), y: c.y + radius * CGFloat(sin(a)))
    }

    var body: some View {
        let atRedline = live && rpm >= rpmRedline
        TimelineView(.periodic(from: .now, by: atRedline ? 0.15 : 1)) { ctx in
            let on = !atRedline || Int(ctx.date.timeIntervalSinceReferenceDate / 0.15) % 2 == 0
            gauge(on: on)
        }
        .aspectRatio(1, contentMode: .fit)
    }

    private func gauge(on: Bool) -> some View {
        GeometryReader { geo in
            let r = min(geo.size.width, geo.size.height) / 2
            let c = CGPoint(x: geo.size.width / 2, y: geo.size.height / 2)
            let current = live ? rpm : 0
            let needleColor = live ? zoneColor(rpm) : Color.gray

            ZStack {
                track(c: c, r: r)
                dots(c: c, r: r, current: current, on: on)
                ticksAndLabels(c: c, r: r)

                NeedleShape(angle: angle(for: current), length: 0.80)
                    .stroke(needleColor, style: StrokeStyle(lineWidth: max(4, r * (daylight ? 0.042 : 0.035)), lineCap: .round))
                    .opacity(on ? 1 : 0.3)
                    .animation(.linear(duration: 0.12), value: current)

                Circle()
                    .fill(Color.black)
                    .overlay(Circle().stroke(Color.white.opacity(0.25), lineWidth: 2))
                    .frame(width: r * 0.26, height: r * 0.26)
                    .position(c)

                // rpm number (small, under the hub)
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text(live ? String(format: "%.0f", rpm) : "--")
                        .font(.system(size: r * 0.14, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundColor(live ? zoneColor(rpm) : .gray)
                    Text("RPM")
                        .font(.system(size: r * 0.06, weight: .semibold))
                        .foregroundColor(.gray)
                }
                .opacity(on ? 1 : 0.3)
                .position(x: c.x, y: c.y + r * 0.26)

                // speed (the main number): centered on the gauge axis; the unit hangs off its right edge
                Text(speedText)
                    .font(.system(size: r * 0.62, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .minimumScaleFactor(0.5)
                    .lineLimit(1)
                    .foregroundColor(daylight ? Color.white : amber)
                    .overlay(alignment: .bottomTrailing) {
                        Text(speedUnit.uppercased())
                            .font(.system(size: r * 0.10, weight: .semibold))
                            .foregroundColor(.gray)
                            .fixedSize()
                            .alignmentGuide(.trailing) { d in d[.leading] - 6 }
                            .offset(y: -r * 0.10)
                    }
                    .position(x: c.x, y: c.y + r * 0.72)
            }
        }
    }

    /// Faint band behind the dots so the scale stays readable when the dots are dark.
    private func track(c: CGPoint, r: CGFloat) -> some View {
        Path { p in
            p.move(to: point(c, r * 0.88, startAngle))
            var deg = startAngle
            while deg <= startAngle + sweep {
                p.addLine(to: point(c, r * 0.88, deg))
                deg += 2
            }
        }
        .stroke(Color.white.opacity(daylight ? 0.10 : 0.05),
                style: StrokeStyle(lineWidth: r * 0.07, lineCap: .round, lineJoin: .round))
    }

    private func dots(c: CGPoint, r: CGFloat, current: Double, on: Bool) -> some View {
        let values = Array(stride(from: 0.0, through: maxRPM, by: 250.0))
        return ZStack {
            ForEach(values, id: \.self) { v in
                dot(v, c: c, r: r, current: current, on: on)
            }
        }
    }

    private func dot(_ v: Double, c: CGPoint, r: CGFloat, current: Double, on: Bool) -> some View {
        let major = v.truncatingRemainder(dividingBy: 1000) == 0
        let lit = live && v <= current
        let blinkOff = lit && v >= rpmRedline && !on
        let opacity: Double = !lit ? (daylight ? 0.40 : 0.22) : (blinkOff ? 0.25 : 1)
        let size = r * (major ? 0.055 : 0.04) * (daylight ? 1.35 : 1.0)
        return Circle()
            .fill(zoneColor(v))
            .opacity(opacity)
            .frame(width: size, height: size)
            .position(point(c, r * 0.88, angle(for: v)))
    }

    private func ticksAndLabels(c: CGPoint, r: CGFloat) -> some View {
        let majors = Array(0...Int(maxRPM / 1000))
        return ZStack {
            ForEach(majors, id: \.self) { i in
                let a = angle(for: Double(i) * 1000)
                Path { p in
                    p.move(to: point(c, r * 0.94, a))
                    p.addLine(to: point(c, r * 0.99, a))
                }
                .stroke(Color.white.opacity(0.5), lineWidth: 2)

                Text("\(i)")
                    .font(.system(size: r * 0.11, weight: .bold, design: .rounded))
                    .foregroundColor(zoneColor(Double(i) * 1000))
                    .position(point(c, r * 0.72, a))
            }
        }
    }
}

/// A line from the gauge center at `angle` degrees, `length` as a fraction of the radius.
/// Animatable so the needle glides between the 10 Hz updates.
struct NeedleShape: Shape {
    var angle: Double
    var length: CGFloat

    var animatableData: Double {
        get { angle }
        set { angle = newValue }
    }

    func path(in rect: CGRect) -> Path {
        let c = CGPoint(x: rect.midX, y: rect.midY)
        let r = min(rect.width, rect.height) / 2 * length
        let a = angle * .pi / 180
        var p = Path()
        p.move(to: c)
        p.addLine(to: CGPoint(x: c.x + r * CGFloat(cos(a)), y: c.y + r * CGFloat(sin(a))))
        return p
    }
}

struct TachGauge_Previews: PreviewProvider {
    static var previews: some View {
        VStack {
            TachGauge(rpm: 3200, live: true, speedText: "62", speedUnit: "mph", rpmWarn: 4800, rpmRedline: 5500)
            TachGauge(rpm: 5700, live: true, speedText: "88", speedUnit: "mph", rpmWarn: 4800, rpmRedline: 5500)
        }
        .padding()
        .background(Color.black)
    }
}
