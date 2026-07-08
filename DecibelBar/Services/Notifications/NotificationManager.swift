import Foundation
import UserNotifications
import OSLog

/// Manages threshold warning notifications with sustain detection and a
/// cooldown to prevent alert spam. Also tracks cumulative exposure duration
/// while the level remains above the active threshold.
@MainActor
final class NotificationManager {

    private let logger = Logger(subsystem: AppInfo.subsystem, category: "Notifications")
    private let center = UNUserNotificationCenter.current()

    private var authorized = false
    private var lastNotified: Date = .distantPast

    /// Timestamp when the current above-threshold streak began, if any.
    private var streakStart: Date?
    /// Accumulated seconds spent above threshold since streak start.
    private(set) var currentExposureSeconds: TimeInterval = 0

    /// Requests notification authorization once, lazily.
    func requestAuthorizationIfNeeded() async {
        let settings = await center.notificationSettings()
        switch settings.authorizationStatus {
        case .authorized, .provisional:
            authorized = true
        case .notDetermined:
            do {
                authorized = try await center.requestAuthorization(options: [.alert, .sound])
            } catch {
                logger.error("Notification authorization failed: \(error.localizedDescription)")
                authorized = false
            }
        default:
            authorized = false
        }
    }

    /// Evaluates the latest level against the threshold and fires a notification
    /// when the level has been sustained above threshold long enough and the
    /// cooldown has elapsed.
    ///
    /// - Returns: The current continuous exposure duration, in seconds.
    @discardableResult
    func evaluate(
        level: Double,
        threshold: Double,
        sustainSeconds: Double,
        cooldown: TimeInterval,
        enabled: Bool,
        deviceName: String,
        now: Date = .now
    ) -> TimeInterval {
        guard enabled, level >= threshold else {
            resetStreak()
            return 0
        }

        if let start = streakStart {
            currentExposureSeconds = now.timeIntervalSince(start)
        } else {
            streakStart = now
            currentExposureSeconds = 0
        }

        let sustained = currentExposureSeconds >= sustainSeconds
        let cooledDown = now.timeIntervalSince(lastNotified) >= cooldown
        if sustained && cooledDown {
            lastNotified = now
            postWarning(level: level, threshold: threshold, deviceName: deviceName)
        }

        return currentExposureSeconds
    }

    private func resetStreak() {
        streakStart = nil
        currentExposureSeconds = 0
    }

    private func postWarning(level: Double, threshold: Double, deviceName: String) {
        guard authorized else { return }
        let content = UNMutableNotificationContent()
        content.title = "Loud Environment Detected"
        content.body = "Ambient sound is around \(level.dBString), above your \(threshold.dBString) threshold. Consider reducing exposure to protect your hearing."
        content.sound = .default
        content.interruptionLevel = .timeSensitive

        let request = UNNotificationRequest(
            identifier: UUID().uuidString,
            content: content,
            trigger: nil
        )
        center.add(request) { [weak self] error in
            if let error {
                self?.logger.error("Failed to post notification: \(error.localizedDescription)")
            }
        }
    }
}
