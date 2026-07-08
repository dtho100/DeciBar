import Foundation
import SwiftUI

/// Transforms a fetched set of `NoiseReading` records into the aggregated
/// structures the dashboard renders. It is intentionally free of persistence
/// concerns; SwiftUI provides the readings via `@Query` and hands them here.
@MainActor
@Observable
final class DashboardViewModel {

    private let settings: SettingsStore

    init(settings: SettingsStore? = nil) {
        self.settings = settings ?? .shared
    }

    private var minutesPerSample: Double {
        SummaryCalculator.minutesPerSample(interval: settings.samplingInterval)
    }

    private var threshold: Double { settings.warningThreshold.value }

    // MARK: Derived data

    func today(from readings: [NoiseReading]) -> DailySummary {
        SummaryCalculator.todaySummary(
            from: readings, threshold: threshold, minutesPerSample: minutesPerSample
        )
    }

    func weekly(from readings: [NoiseReading]) -> [DailySummary] {
        SummaryCalculator.weeklySummaries(
            from: readings, days: 7, threshold: threshold, minutesPerSample: minutesPerSample
        )
    }

    func devices(from readings: [NoiseReading]) -> [DeviceSummary] {
        SummaryCalculator.deviceSummaries(from: readings, minutesPerSample: minutesPerSample)
    }

    func heatmap(from readings: [NoiseReading]) -> [SummaryCalculator.HeatCell] {
        SummaryCalculator.heatmap(from: readings)
    }

    func timeline(from readings: [NoiseReading]) -> [SummaryCalculator.TimelinePoint] {
        SummaryCalculator.timeline(from: readings)
    }

    func deviceChanges(from readings: [NoiseReading]) -> [SummaryCalculator.DeviceChangeMarker] {
        SummaryCalculator.deviceChanges(from: readings)
    }
}
