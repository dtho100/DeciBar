import AppKit
import UserNotifications

/// Minimal app delegate.
///
/// Sets the activation policy to accessory (menu bar only) and acts as the
/// notification center delegate so alerts appear even while the app is
/// foremost.
final class AppDelegate: NSObject, NSApplicationDelegate, UNUserNotificationCenterDelegate {

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        UNUserNotificationCenter.current().delegate = self
    }

    // Show banners/sound even when the app is active.
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }
}
