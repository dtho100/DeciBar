import Foundation

/// How the level is rendered in the macOS menu bar.
enum MenuBarStyle: String, CaseIterable, Identifiable, Codable, Sendable {
    case iconAndValue   // 🔊 64 dB
    case valueOnly      // 64 dB
    case iconOnly       // 🔊

    var id: String { rawValue }

    var label: String {
        switch self {
        case .iconAndValue: "Icon and Level"
        case .valueOnly: "Level Only"
        case .iconOnly: "Icon Only"
        }
    }
}

/// User-selectable warning thresholds, in dB.
enum WarningThreshold: Int, CaseIterable, Identifiable, Codable, Sendable {
    case db75 = 75
    case db80 = 80
    case db85 = 85
    case db90 = 90

    var id: Int { rawValue }
    var value: Double { Double(rawValue) }
    var label: String { "\(rawValue) dB" }
}

/// How often readings are persisted to the store, in seconds.
enum SamplingInterval: Int, CaseIterable, Identifiable, Codable, Sendable {
    case s5 = 5
    case s10 = 10
    case s15 = 15

    var id: Int { rawValue }
    var seconds: TimeInterval { TimeInterval(rawValue) }
    var label: String { "\(rawValue) seconds" }
}

/// Notification cooldown to prevent alert spam, in seconds.
enum NotificationCooldown: Int, CaseIterable, Identifiable, Codable, Sendable {
    case m1 = 60
    case m5 = 300
    case m15 = 900
    case m30 = 1800

    var id: Int { rawValue }
    var seconds: TimeInterval { TimeInterval(rawValue) }

    var label: String {
        switch self {
        case .m1: "1 minute"
        case .m5: "5 minutes"
        case .m15: "15 minutes"
        case .m30: "30 minutes"
        }
    }
}

/// How long history is retained before automatic pruning, in days.
enum RetentionPeriod: Int, CaseIterable, Identifiable, Codable, Sendable {
    case week = 7
    case month = 30
    case quarter = 90
    case year = 365
    case forever = 0

    var id: Int { rawValue }

    var label: String {
        switch self {
        case .week: "1 week"
        case .month: "1 month"
        case .quarter: "3 months"
        case .year: "1 year"
        case .forever: "Forever"
        }
    }
}

/// Preferred color-scheme override for the app's windows.
enum AppearanceMode: String, CaseIterable, Identifiable, Codable, Sendable {
    case system
    case light
    case dark

    var id: String { rawValue }

    var label: String {
        switch self {
        case .system: "System"
        case .light: "Light"
        case .dark: "Dark"
        }
    }
}
