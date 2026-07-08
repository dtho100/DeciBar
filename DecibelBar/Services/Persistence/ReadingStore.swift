import Foundation
import SwiftData
import OSLog

/// Background data store for logging readings and pruning old data.
///
/// Implemented as a `ModelActor` so all writes run off the main thread on a
/// dedicated context, keeping the UI responsive. Reads for the UI are handled
/// separately by SwiftUI `@Query`, while heavier aggregation is done by
/// `SummaryCalculator` on fetched snapshots.
@ModelActor
actor ReadingStore {
    private var logger: Logger { Logger(subsystem: AppInfo.subsystem, category: "ReadingStore") }

    /// Inserts a new reading and saves.
    func log(
        decibel: Double,
        peak: Double,
        deviceName: String,
        deviceKind: AudioDeviceKind,
        timestamp: Date = .now
    ) {
        let reading = NoiseReading(
            timestamp: timestamp,
            decibel: decibel,
            peak: peak,
            deviceName: deviceName,
            deviceKind: deviceKind.rawValue
        )
        modelContext.insert(reading)
        save()
    }

    /// Deletes readings older than the given retention window.
    ///
    /// - Parameter days: Retention in days; `0` disables pruning (keep forever).
    func prune(retentionDays: Int, now: Date = .now) {
        guard retentionDays > 0 else { return }
        guard let cutoff = Calendar.current.date(byAdding: .day, value: -retentionDays, to: now) else { return }
        let predicate = #Predicate<NoiseReading> { $0.timestamp < cutoff }
        do {
            try modelContext.delete(model: NoiseReading.self, where: predicate)
            save()
        } catch {
            logger.error("Prune failed: \(error.localizedDescription)")
        }
    }

    /// Deletes all stored readings.
    func deleteAll() {
        do {
            try modelContext.delete(model: NoiseReading.self)
            save()
        } catch {
            logger.error("Delete all failed: \(error.localizedDescription)")
        }
    }

    /// Fetches lightweight snapshots for CSV export, oldest first.
    func exportSnapshots() -> [ReadingSnapshot] {
        let descriptor = FetchDescriptor<NoiseReading>(
            sortBy: [SortDescriptor(\.timestamp, order: .forward)]
        )
        do {
            return try modelContext.fetch(descriptor).map(ReadingSnapshot.init)
        } catch {
            logger.error("Export fetch failed: \(error.localizedDescription)")
            return []
        }
    }

    private func save() {
        guard modelContext.hasChanges else { return }
        do {
            try modelContext.save()
        } catch {
            logger.error("Save failed: \(error.localizedDescription)")
        }
    }
}

/// A `Sendable` snapshot of a reading for cross-actor transfer (e.g. CSV export).
struct ReadingSnapshot: Sendable {
    let timestamp: Date
    let decibel: Double
    let peak: Double
    let deviceName: String
    let deviceKind: String

    init(_ reading: NoiseReading) {
        timestamp = reading.timestamp
        decibel = reading.decibel
        peak = reading.peak
        deviceName = reading.deviceName
        deviceKind = reading.deviceKind
    }
}
