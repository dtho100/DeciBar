import ServiceManagement
import OSLog

/// Thin wrapper around `SMAppService` for managing the launch-at-login helper.
enum LaunchAtLogin {
    private static let logger = Logger(subsystem: AppInfo.subsystem, category: "LaunchAtLogin")

    /// Whether the main app is currently registered to launch at login.
    static var isEnabled: Bool {
        SMAppService.mainApp.status == .enabled
    }

    /// Registers or unregisters the app for launch at login.
    static func setEnabled(_ enabled: Bool) {
        do {
            if enabled {
                if SMAppService.mainApp.status != .enabled {
                    try SMAppService.mainApp.register()
                }
            } else {
                if SMAppService.mainApp.status == .enabled {
                    try SMAppService.mainApp.unregister()
                }
            }
        } catch {
            logger.error("Failed to update launch-at-login state: \(error.localizedDescription)")
        }
    }
}
