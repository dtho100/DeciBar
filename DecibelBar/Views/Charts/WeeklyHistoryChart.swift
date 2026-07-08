import SwiftUI
import Charts

/// Apple Health-inspired weekly history chart showing daily averages as a line
/// with an area gradient, plus daily peaks as a secondary line.
struct WeeklyHistoryChart: View {
    let summaries: [DailySummary]

    @State private var selectedDate: Date?

    private var maxValue: Double {
        (summaries.map(\.peak).max() ?? AppInfo.maxDecibel) + 5
    }

    private var selected: DailySummary? {
        guard let selectedDate else { return nil }
        return summaries.min {
            abs($0.date.timeIntervalSince(selectedDate)) < abs($1.date.timeIntervalSince(selectedDate))
        }
    }

    var body: some View {
        Chart {
            ForEach(summaries) { summary in
                AreaMark(
                    x: .value("Day", summary.date, unit: .day),
                    y: .value("Average", summary.average)
                )
                .foregroundStyle(
                    LinearGradient(
                        colors: [Color.accentColor.opacity(0.28), Color.accentColor.opacity(0.02)],
                        startPoint: .top, endPoint: .bottom
                    )
                )
                .interpolationMethod(.catmullRom)

                LineMark(
                    x: .value("Day", summary.date, unit: .day),
                    y: .value("Average", summary.average),
                    series: .value("Metric", "Average")
                )
                .foregroundStyle(Color.accentColor)
                .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round))
                .interpolationMethod(.catmullRom)
                .symbol {
                    Circle().fill(Color.accentColor).frame(width: 6, height: 6)
                }

                LineMark(
                    x: .value("Day", summary.date, unit: .day),
                    y: .value("Peak", summary.peak),
                    series: .value("Metric", "Peak")
                )
                .foregroundStyle(LoudnessZone.loud.color)
                .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [4, 3]))
                .interpolationMethod(.catmullRom)
            }

            if let selected, selected.hasData {
                RuleMark(x: .value("Day", selected.date, unit: .day))
                    .foregroundStyle(.secondary.opacity(0.4))
                    .annotation(position: .top, overflowResolution: .init(x: .fit, y: .disabled)) {
                        calloutView(selected)
                    }
            }
        }
        .chartForegroundStyleScale([
            "Average": Color.accentColor,
            "Peak": LoudnessZone.loud.color,
        ])
        .chartYScale(domain: AppInfo.minDecibel...maxValue)
        .chartYAxis {
            AxisMarks(position: .leading, values: .automatic(desiredCount: 4)) { value in
                AxisGridLine().foregroundStyle(.quaternary)
                AxisValueLabel {
                    if let dB = value.as(Double.self) {
                        Text("\(Int(dB))")
                    }
                }
            }
        }
        .chartXAxis {
            AxisMarks(values: .stride(by: .day)) { value in
                AxisValueLabel(format: .dateTime.weekday(.abbreviated))
            }
        }
        .chartXSelection(value: $selectedDate)
        .frame(height: 220)
    }

    private func calloutView(_ summary: DailySummary) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(Formatters.monthDay.string(from: summary.date))
                .font(.caption.weight(.semibold))
            HStack(spacing: 4) {
                Circle().fill(Color.accentColor).frame(width: 6, height: 6)
                Text("Avg \(summary.average.dBString)")
            }
            HStack(spacing: 4) {
                Circle().fill(LoudnessZone.loud.color).frame(width: 6, height: 6)
                Text("Peak \(summary.peak.dBString)")
            }
        }
        .font(.caption2)
        .padding(8)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .shadow(radius: 4, y: 2)
    }
}
