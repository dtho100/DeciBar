import Foundation
import SwiftData

/// A single ambient-noise measurement persisted to the store.
///
/// Readings are logged at the user-configured sampling interval (5–15 s) rather
/// than on every microphone callback, keeping the store compact and queries fast.
@Model
final class NoiseReading {
    /// Stable identifier for the reading.
    @Attribute(.unique) var id: UUID

    /// The moment the reading was captured.
    var timestamp: Date

    /// Smoothed estimated ambient level, in dB SPL (estimate).
    var decibel: Double

    /// Highest instantaneous level observed during the sampling window, in dB.
    var peak: Double

    /// Name of the active audio output device at capture time.
    var deviceName: String

    /// Coarse transport classification of the device, stored for fast grouping.
    var deviceKind: String

    init(
        id: UUID = UUID(),
        timestamp: Date = .now,
        decibel: Double,
        peak: Double,
        deviceName: String,
        deviceKind: String
    ) {
        self.id = id
        self.timestamp = timestamp
        self.decibel = decibel
        self.peak = peak
        self.deviceName = deviceName
        self.deviceKind = deviceKind
    }
}

extension NoiseReading {
    /// The loudness zone this reading falls into.
    var zone: LoudnessZone { LoudnessZone(decibel: decibel) }
}
