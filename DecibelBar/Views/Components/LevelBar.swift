import SwiftUI

/// A slim horizontal level bar with zone coloring, used in the menu bar popover
/// for an at-a-glance live reading.
struct LevelBar: View {
    let level: Double
    let threshold: Double

    private let range = AppInfo.minDecibel...AppInfo.maxDecibel

    private var fraction: Double {
        let span = range.upperBound - range.lowerBound
        return ((level - range.lowerBound) / span).clamped(to: 0...1)
    }

    private var thresholdFraction: Double {
        let span = range.upperBound - range.lowerBound
        return ((threshold - range.lowerBound) / span).clamped(to: 0...1)
    }

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(.quaternary)

                Capsule()
                    .fill(
                        LinearGradient(
                            colors: [
                                LoudnessZone.quiet.color,
                                LoudnessZone.moderate.color,
                                LoudnessZone.elevated.color,
                                LoudnessZone.loud.color,
                                LoudnessZone.dangerous.color,
                            ],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: max(6, geo.size.width * fraction))
                    .animation(.smooth(duration: 0.3), value: fraction)

                Rectangle()
                    .fill(Color.primary.opacity(0.5))
                    .frame(width: 2)
                    .offset(x: geo.size.width * thresholdFraction)
            }
        }
        .frame(height: 8)
        .clipShape(Capsule())
    }
}
