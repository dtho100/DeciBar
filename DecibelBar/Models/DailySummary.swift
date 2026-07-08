import Foundation

/// Aggregated statistics for a single calendar day.
///
/// This is a value type computed on demand from `NoiseReading` records rather
/// than a persisted model, which keeps the store normalized and avoids stale
/// duplicate aggregates. It is `Identifiable`/`Sendable` for use in SwiftUI and
/// Swift Charts.
struct DailySummary: Identifiable, Hashable, Sendable {
    var id: Date { date }

    /// Start-of-day for the summarized date.
    let date: Date

    /// Mean estimated level across the day, in dB.
    let average: Double

    /// Highest peak observed during the day, in dB.
    let peak: Double

    /// Total minutes spent above the active warning threshold.
    let exposureMinutes: Double

    /// Number of readings that contributed to the summary.
    let sampleCount: Int

    static func empty(for date: Date) -> DailySummary {
        DailySummary(date: date, average: 0, peak: 0, exposureMinutes: 0, sampleCount: 0)
    }

    var hasData: Bool { sampleCount > 0 }
}
