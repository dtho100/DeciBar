import SwiftUI
import Charts

/// A horizontally scrollable 24-hour timeline of today's readings with
/// color-coded loudness zones and device-change markers.
struct TimelineChart: View {
    let points: [SummaryCalculator.TimelinePoint]
    let deviceChanges: [SummaryCalculator.DeviceChangeMarker]

    private var startOfDay: Date { Date().startOfDay }
    private var endOfDay: Date {
        Calendar.current.date(byAdding: .day, value: 1, to: startOfDay) ?? Date()
    }

    var body: some View {
        if points.isEmpty {
            EmptyStateView(
                title: "No readings yet today",
                message: "Your 24-hour timeline appears here as data is collected.",
                systemImage: "clock"
            )
            .frame(height: 180)
        } else {
            ScrollView(.horizontal, showsIndicators: false) {
                chart
                    .frame(width: 1100, height: 200)
                    .padding(.vertical, 4)
            }
        }
    }

    private var chart: some View {
        Chart {
            ForEach(points) { point in
                AreaMark(
                    x: .value("Time", point.timestamp),
                    y: .value("Level", point.decibel)
                )
                .foregroundStyle(
                    LinearGradient(
                        colors: [point.zone.color.opacity(0.5), point.zone.color.opacity(0.05)],
                        startPoint: .top, endPoint: .bottom
                    )
                )
                .interpolationMethod(.monotone)

                LineMark(
                    x: .value("Time", point.timestamp),
                    y: .value("Level", point.decibel)
                )
                .foregroundStyle(point.zone.color)
                .lineStyle(StrokeStyle(lineWidth: 2, lineCap: .round))
                .interpolationMethod(.monotone)
            }

            ForEach(deviceChanges) { marker in
                RuleMark(x: .value("Time", marker.timestamp))
                    .foregroundStyle(.secondary.opacity(0.35))
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [3, 3]))
                    .annotation(position: .top, spacing: 2) {
                        Label(marker.deviceName, systemImage: marker.kind.symbolName)
                            .font(.system(size: 9, weight: .medium))
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 2)
                            .background(.regularMaterial, in: Capsule())
                    }
            }
        }
        .chartYScale(domain: AppInfo.minDecibel...AppInfo.maxDecibel)
        .chartXScale(domain: startOfDay...endOfDay)
        .chartXAxis {
            AxisMarks(values: .stride(by: .hour, count: 2)) { _ in
                AxisGridLine().foregroundStyle(.quaternary)
                AxisValueLabel(format: .dateTime.hour())
            }
        }
        .chartYAxis {
            AxisMarks(position: .leading, values: .stride(by: 20)) { value in
                AxisGridLine().foregroundStyle(.quaternary)
                AxisValueLabel {
                    if let dB = value.as(Double.self) { Text("\(Int(dB))") }
                }
            }
        }
        .animation(.smooth, value: points.count)
    }
}

private extension SummaryCalculator.TimelinePoint {
    var zone: LoudnessZone { LoudnessZone(decibel: decibel) }
}
