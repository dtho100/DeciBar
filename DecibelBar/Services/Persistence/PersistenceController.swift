import Foundation
import SwiftData
import OSLog

/// Owns the SwiftData `ModelContainer` for the app.
///
/// A single shared container is created with a persistent on-disk store. All UI
/// reads go through SwiftUI's `@Query` using this container's main context,
/// while background logging uses a dedicated `ModelContext`.
enum PersistenceController {
    private static let logger = Logger(subsystem: AppInfo.subsystem, category: "Persistence")

    static let shared: ModelContainer = {
        let schema = Schema([NoiseReading.self])
        let configuration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: false,
            allowsSave: true
        )
        do {
            return try ModelContainer(for: schema, configurations: [configuration])
        } catch {
            logger.error("Failed to create persistent container: \(error.localizedDescription). Falling back to in-memory store.")
            let fallback = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
            // If even the in-memory store fails, the app cannot function.
            // swiftlint:disable:next force_try
            return try! ModelContainer(for: schema, configurations: [fallback])
        }
    }()
}
