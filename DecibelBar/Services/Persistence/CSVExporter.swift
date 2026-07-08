import Foundation
import OSLog

/// Serializes reading snapshots to CSV for user export.
enum CSVExporter {
    private static let logger = Logger(subsystem: AppInfo.subsystem, category: "CSVExporter")

    /// Builds a CSV document from snapshots.
    static func makeCSV(from snapshots: [ReadingSnapshot]) -> String {
        var lines = ["Timestamp,Decibel,Peak,Device,DeviceKind"]
        lines.reserveCapacity(snapshots.count + 1)
        for snapshot in snapshots {
            let timestamp = Formatters.csvTimestamp.string(from: snapshot.timestamp)
            let device = escape(snapshot.deviceName)
            let kind = escape(AudioDeviceKind(rawValue: snapshot.deviceKind)?.label ?? snapshot.deviceKind)
            let decibel = String(format: "%.1f", snapshot.decibel)
            let peak = String(format: "%.1f", snapshot.peak)
            lines.append("\(timestamp),\(decibel),\(peak),\(device),\(kind)")
        }
        return lines.joined(separator: "\n")
    }

    /// Escapes a CSV field, quoting when it contains special characters.
    private static func escape(_ field: String) -> String {
        guard field.contains(where: { $0 == "," || $0 == "\"" || $0 == "\n" }) else { return field }
        let escaped = field.replacingOccurrences(of: "\"", with: "\"\"")
        return "\"\(escaped)\""
    }
}
