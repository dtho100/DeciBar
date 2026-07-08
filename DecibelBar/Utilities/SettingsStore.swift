import SwiftUI
import Observation

/// Central, observable settings store backed by `UserDefaults`.
///
/// Uses the Observation framework so SwiftUI views and view models update
/// automatically when a preference changes. All persistence goes through a
/// single suite to keep reads/writes cheap.
@Observable
@MainActor
final class SettingsStore {
    static let shared = SettingsStore()

    private let defaults: UserDefaults

    // MARK: Backed properties

    var menuBarStyle: MenuBarStyle {
        didSet { defaults.set(menuBarStyle.rawValue, forKey: Keys.menuBarStyle) }
    }

    var warningThreshold: WarningThreshold {
        didSet { defaults.set(warningThreshold.rawValue, forKey: Keys.warningThreshold) }
    }

    var samplingInterval: SamplingInterval {
        didSet { defaults.set(samplingInterval.rawValue, forKey: Keys.samplingInterval) }
    }

    var notificationCooldown: NotificationCooldown {
        didSet { defaults.set(notificationCooldown.rawValue, forKey: Keys.notificationCooldown) }
    }

    var retentionPeriod: RetentionPeriod {
        didSet { defaults.set(retentionPeriod.rawValue, forKey: Keys.retentionPeriod) }
    }

    var appearance: AppearanceMode {
        didSet { defaults.set(appearance.rawValue, forKey: Keys.appearance) }
    }

    var warningsEnabled: Bool {
        didSet { defaults.set(warningsEnabled, forKey: Keys.warningsEnabled) }
    }

    var launchAtLogin: Bool {
        didSet {
            defaults.set(launchAtLogin, forKey: Keys.launchAtLogin)
            LaunchAtLogin.setEnabled(launchAtLogin)
        }
    }

    /// Seconds the level must remain above threshold before a warning fires.
    var warningSustainSeconds: Double {
        didSet { defaults.set(warningSustainSeconds, forKey: Keys.warningSustain) }
    }

    // MARK: Init

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults

        defaults.register(defaults: [
            Keys.menuBarStyle: MenuBarStyle.iconAndValue.rawValue,
            Keys.warningThreshold: WarningThreshold.db85.rawValue,
            Keys.samplingInterval: SamplingInterval.s10.rawValue,
            Keys.notificationCooldown: NotificationCooldown.m5.rawValue,
            Keys.retentionPeriod: RetentionPeriod.month.rawValue,
            Keys.appearance: AppearanceMode.system.rawValue,
            Keys.warningsEnabled: true,
            Keys.launchAtLogin: false,
            Keys.warningSustain: 5.0,
        ])

        menuBarStyle = MenuBarStyle(rawValue: defaults.string(forKey: Keys.menuBarStyle) ?? "") ?? .iconAndValue
        warningThreshold = WarningThreshold(rawValue: defaults.integer(forKey: Keys.warningThreshold)) ?? .db85
        samplingInterval = SamplingInterval(rawValue: defaults.integer(forKey: Keys.samplingInterval)) ?? .s10
        notificationCooldown = NotificationCooldown(rawValue: defaults.integer(forKey: Keys.notificationCooldown)) ?? .m5
        retentionPeriod = RetentionPeriod(rawValue: defaults.integer(forKey: Keys.retentionPeriod)) ?? .month
        appearance = AppearanceMode(rawValue: defaults.string(forKey: Keys.appearance) ?? "") ?? .system
        warningsEnabled = defaults.bool(forKey: Keys.warningsEnabled)
        launchAtLogin = defaults.bool(forKey: Keys.launchAtLogin)
        warningSustainSeconds = defaults.double(forKey: Keys.warningSustain)
    }

    /// Preferred SwiftUI color scheme, or `nil` to follow the system.
    var preferredColorScheme: ColorScheme? {
        switch appearance {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }

    private enum Keys {
        static let menuBarStyle = "menuBarStyle"
        static let warningThreshold = "warningThreshold"
        static let samplingInterval = "samplingInterval"
        static let notificationCooldown = "notificationCooldown"
        static let retentionPeriod = "retentionPeriod"
        static let appearance = "appearance"
        static let warningsEnabled = "warningsEnabled"
        static let launchAtLogin = "launchAtLogin"
        static let warningSustain = "warningSustainSeconds"
    }
}
