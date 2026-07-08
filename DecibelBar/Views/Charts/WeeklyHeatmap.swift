import SwiftUI

/// Apple Health-inspired weekly heatmap. Columns are weekdays (Mon–Sun), rows
/// are hours of the day, and color intensity encodes average loudness.
struct WeeklyHeatmap: View {
    let cells: [SummaryCalculator.HeatCell]

    /// Weekday order Monday...Sunday mapped to Calendar weekday values (2...1).
    private let weekdayOrder = [2, 3, 4, 5, 6, 7, 1]
    private let weekdayLabels = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
    /// Displayed hour rows, grouped into 3-hour bands for compactness.
    private let hourBands = stride(from: 0, to: 24, by: 3).map { $0 }

    private func average(weekday: Int, hourBand: Int) -> (value: Double, count: Int) {
        let band = cells.filter { $0.weekday == weekday && $0.hour >= hourBand && $0.hour < hourBand + 3 && $0.sampleCount > 0 }
        guard !band.isEmpty else { return (0, 0) }
        let total = band.reduce(0.0) { $0 + $1.average * Double($1.sampleCount) }
        let count = band.reduce(0) { $0 + $1.sampleCount }
        return (count > 0 ? total / Double(count) : 0, count)
    }

    var body: some View {
        VStack(spacing: 6) {
            HStack(spacing: 6) {
                Text("")
                    .frame(width: 46, alignment: .leading)
                ForEach(Array(weekdayLabels.enumerated()), id: \.offset) { _, label in
                    Text(label)
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                }
            }

            ForEach(hourBands, id: \.self) { band in
                HStack(spacing: 6) {
                    Text(hourLabel(band))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .frame(width: 46, alignment: .leading)
                    ForEach(weekdayOrder, id: \.self) { weekday in
                        let entry = average(weekday: weekday, hourBand: band)
                        cellView(value: entry.value, hasData: entry.count > 0)
                    }
                }
            }

            legend
                .padding(.top, 6)
        }
    }

    private func cellView(value: Double, hasData: Bool) -> some View {
        RoundedRectangle(cornerRadius: 6, style: .continuous)
            .fill(hasData ? LoudnessZone(decibel: value).color.opacity(intensity(value)) : Color.primary.opacity(0.05))
            .frame(height: 26)
            .frame(maxWidth: .infinity)
            .overlay {
                if hasData {
                    Text("\(Int(value.rounded()))")
                        .font(.system(size: 9, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.9))
                }
            }
    }

    /// Opacity mapped from the meter's dynamic range for a subtle-to-bold ramp.
    private func intensity(_ value: Double) -> Double {
        let fraction = ((value - AppInfo.minDecibel) / (AppInfo.maxDecibel - AppInfo.minDecibel)).clamped(to: 0...1)
        return 0.35 + fraction * 0.65
    }

    private func hourLabel(_ hour: Int) -> String {
        let comps = DateComponents(hour: hour)
        if let date = Calendar.current.date(from: comps) {
            return Formatters.hour.string(from: date)
        }
        return "\(hour):00"
    }

    private var legend: some View {
        HStack(spacing: 8) {
            Text("Quieter")
                .font(.caption2)
                .foregroundStyle(.secondary)
            ForEach(LoudnessZone.allCases) { zone in
                RoundedRectangle(cornerRadius: 3)
                    .fill(zone.color)
                    .frame(width: 22, height: 10)
            }
            Text("Louder")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
    }
}
