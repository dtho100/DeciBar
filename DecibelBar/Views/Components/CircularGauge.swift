import SwiftUI

/// A large animated circular gauge showing the current level relative to the
/// meter's range, colored by loudness zone and marked with the active
/// threshold. Inspired by the Apple Watch Noise app.
struct CircularGauge: View {
    let level: Double
    let peak: Double
    let threshold: Double
    var zone: LoudnessZone

    private let range = AppInfo.minDecibel...AppInfo.maxDecibel
    private let gapFraction: Double = 0.22  // open bottom arc

    private var progress: Double {
        let span = range.upperBound - range.lowerBound
        return ((level - range.lowerBound) / span).clamped(to: 0...1)
    }

    private var thresholdFraction: Double {
        let span = range.upperBound - range.lowerBound
        return ((threshold - range.lowerBound) / span).clamped(to: 0...1)
    }

    private var trackFraction: Double { 1 - gapFraction }
    private var startAngle: Angle { .degrees(90 + (gapFraction * 360) / 2) }

    var body: some View {
        ZStack {
            track
            progressArc
            thresholdTick
            centerContent
        }
        .padding(24)
        .animation(.smooth(duration: 0.45), value: level)
    }

    private var track: some View {
        Circle()
            .trim(from: 0, to: trackFraction)
            .stroke(
                Color.primary.opacity(0.08),
                style: StrokeStyle(lineWidth: 22, lineCap: .round)
            )
            .rotationEffect(startAngle)
    }

    private var progressArc: some View {
        Circle()
            .trim(from: 0, to: trackFraction * progress)
            .stroke(
                AngularGradient(
                    gradient: Gradient(colors: [
                        LoudnessZone.quiet.color,
                        LoudnessZone.moderate.color,
                        LoudnessZone.elevated.color,
                        LoudnessZone.loud.color,
                        LoudnessZone.dangerous.color,
                    ]),
                    center: .center,
                    startAngle: startAngle,
                    endAngle: startAngle + .degrees(trackFraction * 360)
                ),
                style: StrokeStyle(lineWidth: 22, lineCap: .round)
            )
            .rotationEffect(startAngle)
            .shadow(color: zone.color.opacity(0.35), radius: 8, y: 2)
    }

    private var thresholdTick: some View {
        GeometryReader { geo in
            let size = min(geo.size.width, geo.size.height)
            let radius = size / 2 - 11
            let angle = startAngle + .degrees(trackFraction * 360 * thresholdFraction)
            let center = CGPoint(x: geo.size.width / 2, y: geo.size.height / 2)
            let point = CGPoint(
                x: center.x + radius * cos(CGFloat(angle.radians)),
                y: center.y + radius * sin(CGFloat(angle.radians))
            )
            Capsule()
                .fill(Color.primary.opacity(0.55))
                .frame(width: 4, height: 26)
                .position(point)
                .rotationEffect(.degrees(angle.degrees + 90), anchor: .center)
        }
    }

    private var centerContent: some View {
        VStack(spacing: 2) {
            Text("\(Int(level.rounded()))")
                .font(.system(size: 72, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(.primary)
                .contentTransition(.numericText(value: level))
            Text("dB")
                .font(.title3.weight(.medium))
                .foregroundStyle(.secondary)
            Label(zone.label, systemImage: zone.symbolName)
                .font(.callout.weight(.semibold))
                .foregroundStyle(zone.color)
                .padding(.top, 6)
        }
    }
}
