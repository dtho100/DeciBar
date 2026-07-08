import Foundation
import SwiftUI
import UniformTypeIdentifiers
import OSLog

/// Backs the Settings window's data actions (CSV export, delete all) and holds
/// transient UI state such as export status.
@MainActor
@Observable
final class SettingsViewModel {

    private let store: ReadingStore
    private let logger = Logger(subsystem: AppInfo.subsystem, category: "SettingsViewModel")

    /// Presented CSV document, set when an export is ready to save.
    var exportDocument: CSVDocument?
    /// Controls the file exporter sheet.
    var isExporting = false
    /// Controls the delete-all confirmation dialog.
    var isConfirmingDelete = false
    /// Whether an export is currently being generated.
    var isPreparingExport = false
    /// Latest status message for user feedback.
    var statusMessage: String?

    init(store: ReadingStore) {
        self.store = store
    }

    /// Generates a CSV export document from all stored readings.
    func prepareExport() async {
        isPreparingExport = true
        defer { isPreparingExport = false }
        let snapshots = await store.exportSnapshots()
        guard !snapshots.isEmpty else {
            statusMessage = "No history to export yet."
            return
        }
        let csv = CSVExporter.makeCSV(from: snapshots)
        exportDocument = CSVDocument(text: csv)
        isExporting = true
    }

    /// Suggested filename for the export.
    var exportFilename: String {
        let stamp = Formatters.csvTimestamp.string(from: .now).prefix(10)
        return "DecibelBar-History-\(stamp).csv"
    }

    /// Deletes all stored history.
    func deleteAll() async {
        await store.deleteAll()
        statusMessage = "All history deleted."
    }

    func handleExportResult(_ result: Result<URL, Error>) {
        switch result {
        case .success:
            statusMessage = "History exported successfully."
        case .failure(let error):
            statusMessage = "Export failed: \(error.localizedDescription)"
            logger.error("Export failed: \(error.localizedDescription)")
        }
        exportDocument = nil
    }
}

/// A minimal `FileDocument` wrapping CSV text for the SwiftUI file exporter.
struct CSVDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.commaSeparatedText] }

    var text: String

    init(text: String) { self.text = text }

    init(configuration: ReadConfiguration) throws {
        if let data = configuration.file.regularFileContents {
            text = String(decoding: data, as: UTF8.self)
        } else {
            text = ""
        }
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: Data(text.utf8))
    }
}
