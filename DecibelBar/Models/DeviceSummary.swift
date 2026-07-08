import Foundation

/// Aggregated statistics grouped by output device.
///
/// Computed on demand from `NoiseReading` records so it always reflects the
/// current retention window without extra persistence.
struct DeviceSummary: Identifiable, Hashable, Sendable {
    var id: String { deviceName }

    /// Human-readable device name (e.g. "AirPods Pro").
    let deviceName: String

    /// Coarse transport classification used for iconography.
    let kind: AudioDeviceKind

    /// Mean estimated level while this device was active, in dB.
    let average: Double

    /// Highest peak observed while this device was active, in dB.
    let peak: Double

    /// Total minutes this device was the active output during logging.
    let exposureMinutes: Double

    /// Number of readings attributed to this device.
    let sampleCount: Int
}
