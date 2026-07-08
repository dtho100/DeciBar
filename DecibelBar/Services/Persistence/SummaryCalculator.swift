import Foundation

/// Pure, testable aggregation helpers that turn raw `NoiseReading` records into
/// the summary structures consumed by the dashboard and charts.
///
/// All methods are static and side-effect free, operating on arrays fetched by
/// the caller. This keeps SwiftData queries simple and aggregation fast.
enum SummaryCalculator {

    /// Approximate minutes each reading represents, derived from the sampling
    /// interval, used to estimate exposure duration.
    static func minutesPerSample(interval: SamplingInterval) -> Double {
        interval.seconds / 60.0
    }

    // MARK: Daily summaries

    /// Builds per-day summaries for the given readings.
    static func dailySummaries(
        from readings: [NoiseReading],
        threshold: Double,
        minutesPerSample: Double,
        calendar: Calendar = .current
    ) -> [DailySummary] {
        let grouped = Dictionary(grouping: readings) { calendar.startOfDay(for: $0.timestamp) }
        return grouped.map { date, items in
            summarize(day: date, readings: items, threshold: threshold, minutesPerSample: minutesPerSample)
        }
        .sorted { $0.date < $1.date }
    }

    /// Produces exactly one summary per day for the trailing `days` window,
    /// inserting empty summaries for days with no data so charts show a
    /// continuous axis.
    static func weeklySummaries(
        from readings: [NoiseReading],
        days: Int,
        threshold: Double,
        minutesPerSample: Double,
        now: Date = .now,
        calendar: Calendar = .current
    ) -> [DailySummary] {
        let summaries = dailySummaries(
            from: readings, threshold: threshold, minutesPerSample: minutesPerSample, calendar: calendar
        )
        let byDate = Dictionary(uniqueKeysWithValues: summaries.map { ($0.date, $0) })
        let today = calendar.startOfDay(for: now)

        return (0..<days).reversed().compactMap { offset -> DailySummary? in
            guard let date = calendar.date(byAdding: .day, value: -offset, to: today) else { return nil }
            return byDate[date] ?? .empty(for: date)
        }
    }

    private static func summarize(
        day: Date,
        readings: [NoiseReading],
        threshold: Double,
        minutesPerSample: Double
    ) -> DailySummary {
        guard !readings.isEmpty else { return .empty(for: day) }
        let levels = readings.map(\.decibel)
        let average = levels.reduce(0, +) / Double(levels.count)
        let peak = readings.map(\.peak).max() ?? levels.max() ?? 0
        let aboveCount = readings.filter { $0.decibel >= threshold }.count
        return DailySummary(
            date: day,
            average: average,
            peak: peak,
            exposureMinutes: Double(aboveCount) * minutesPerSample,
            sampleCount: readings.count
        )
    }

    // MARK: Device summaries

    static func deviceSummaries(
        from readings: [NoiseReading],
        minutesPerSample: Double
    ) -> [DeviceSummary] {
        let grouped = Dictionary(grouping: readings) { $0.deviceName }
        return grouped.map { name, items in
            let levels = items.map(\.decibel)
            let average = levels.reduce(0, +) / Double(levels.count)
            let peak = items.map(\.peak).max() ?? 0
            let kind = AudioDeviceKind(rawValue: items.first?.deviceKind ?? "") ?? .unknown
            return DeviceSummary(
                deviceName: name,
                kind: kind,
                average: average,
                peak: peak,
                exposureMinutes: Double(items.count) * minutesPerSample,
                sampleCount: items.count
            )
        }
        .sorted { $0.exposureMinutes > $1.exposureMinutes }
    }

    // MARK: Today

    static func todaySummary(
        from readings: [NoiseReading],
        threshold: Double,
        minutesPerSample: Double,
        now: Date = .now,
        calendar: Calendar = .current
    ) -> DailySummary {
        let start = calendar.startOfDay(for: now)
        let today = readings.filter { $0.timestamp >= start }
        return summarize(day: start, readings: today, threshold: threshold, minutesPerSample: minutesPerSample)
    }

    // MARK: Heatmap

    /// A single heatmap cell: weekday (1=Sun...7=Sat per Calendar) × hour.
    struct HeatCell: Identifiable, Hashable, Sendable {
        var id: Int { weekday * 100 + hour }
        let weekday: Int    // 1...7
        let hour: Int       // 0...23
        let average: Double  // 0 when no data
        let sampleCount: Int
    }

    /// Builds a 7×24 grid of average levels for the heatmap.
    static func heatmap(
        from readings: [NoiseReading],
        calendar: Calendar = .current
    ) -> [HeatCell] {
        struct Key: Hashable { let weekday: Int; let hour: Int }
        var sums: [Key: Double] = [:]
        var counts: [Key: Int] = [:]

        for reading in readings {
            let comps = calendar.dateComponents([.weekday, .hour], from: reading.timestamp)
            guard let weekday = comps.weekday, let hour = comps.hour else { continue }
            let key = Key(weekday: weekday, hour: hour)
            sums[key, default: 0] += reading.decibel
            counts[key, default: 0] += 1
        }

        var cells: [HeatCell] = []
        cells.reserveCapacity(7 * 24)
        for weekday in 1...7 {
            for hour in 0...23 {
                let key = Key(weekday: weekday, hour: hour)
                let count = counts[key] ?? 0
                let avg = count > 0 ? (sums[key] ?? 0) / Double(count) : 0
                cells.append(HeatCell(weekday: weekday, hour: hour, average: avg, sampleCount: count))
            }
        }
        return cells
    }

    // MARK: Timeline

    /// A point on the 24-hour timeline.
    struct TimelinePoint: Identifiable, Hashable, Sendable {
        var id: Date { timestamp }
        let timestamp: Date
        let decibel: Double
        let peak: Double
        let deviceName: String
    }

    /// A marker where the active output device changed during the day.
    struct DeviceChangeMarker: Identifiable, Hashable, Sendable {
        var id: Date { timestamp }
        let timestamp: Date
        let deviceName: String
        let kind: AudioDeviceKind
    }

    /// Extracts today's timeline points sorted by time.
    static func timeline(
        from readings: [NoiseReading],
        now: Date = .now,
        calendar: Calendar = .current
    ) -> [TimelinePoint] {
        let start = calendar.startOfDay(for: now)
        return readings
            .filter { $0.timestamp >= start }
            .sorted { $0.timestamp < $1.timestamp }
            .map { TimelinePoint(timestamp: $0.timestamp, decibel: $0.decibel, peak: $0.peak, deviceName: $0.deviceName) }
    }

    /// Detects device-change markers across today's readings.
    static func deviceChanges(
        from readings: [NoiseReading],
        now: Date = .now,
        calendar: Calendar = .current
    ) -> [DeviceChangeMarker] {
        let start = calendar.startOfDay(for: now)
        let sorted = readings
            .filter { $0.timestamp >= start }
            .sorted { $0.timestamp < $1.timestamp }

        var markers: [DeviceChangeMarker] = []
        var lastDevice: String?
        for reading in sorted where reading.deviceName != lastDevice {
            let kind = AudioDeviceKind(rawValue: reading.deviceKind) ?? .unknown
            markers.append(DeviceChangeMarker(timestamp: reading.timestamp, deviceName: reading.deviceName, kind: kind))
            lastDevice = reading.deviceName
        }
        return markers
    }
}
