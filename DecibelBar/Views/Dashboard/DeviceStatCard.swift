import SwiftUI

/// A card summarizing one device's average, peak, and exposure time. Used in the
/// dashboard's device statistics grid, sorted by highest exposure.
struct DeviceStatCard: View {
    let summary: DeviceSummary

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                Image(systemName: summary.kind.symbolName)
                    .font(.title3)
                    .foregroundStyle(.white)
                    .frame(width: 38, height: 38)
                    .background(LoudnessZone(decibel: summary.average).color.gradient, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                VStack(alignment: .leading, spacing: 1) {
                    Text(summary.deviceName)
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(1)
                    Text(summary.kind.label)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }

            HStack(spacing: 0) {
                metric("Average", value: summary.average.dBString)
                Divider().frame(height: 30)
                metric("Peak", value: summary.peak.dBString)
                Divider().frame(height: 30)
                metric("Exposure", value: Formatters.duration(minutes: summary.exposureMinutes))
            }
        }
        .padding(16)
        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func metric(_ title: String, value: String) -> some View {
        VStack(spacing: 3) {
            Text(value)
                .font(.callout.weight(.semibold))
                .monospacedDigit()
            Text(title)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}
