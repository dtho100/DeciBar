import AppKit
import SwiftUI
import Observation

/// Centralizes opening the app's auxiliary windows and activating the app,
/// since menu bar extras don't activate the app by default.
@MainActor
@Observable
final class WindowManager {
    static let dashboardID = "dashboard"
    static let settingsID = "settings"

    /// Opens a window by id and brings the app forward.
    func open(_ id: String, using openWindow: OpenWindowAction) {
        NSApp.activate(ignoringOtherApps: true)
        openWindow(id: id)
        // Ensure the newly opened window is focused above others.
        DispatchQueue.main.async {
            NSApp.windows
                .first { $0.identifier?.rawValue == id || $0.title == Self.title(for: id) }?
                .makeKeyAndOrderFront(nil)
        }
    }

    private static func title(for id: String) -> String {
        switch id {
        case dashboardID: "Dashboard"
        case settingsID: "Settings"
        default: ""
        }
    }
}
