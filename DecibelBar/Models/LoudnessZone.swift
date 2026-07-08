import SwiftUI

/// Perceptual loudness zones inspired by the Apple Watch Noise app and the
/// Health app's color language. Boundaries are expressed in estimated dB SPL.
enum LoudnessZone: Int, CaseIterable, Identifiable, Sendable {
    case quiet      // < 50 dB
    case moderate   // 50–69 dB
    case elevated   // 70–79 dB
    case loud       // 80–89 dB
    case dangerous  // >= 90 dB

    var id: Int { rawValue }

    /// Classifies a decibel value into a zone.
    init(decibel: Double) {
        switch decibel {
        case ..<50: self = .quiet
        case 50..<70: self = .moderate
        case 70..<80: self = .elevated
        case 80..<90: self = .loud
        default: self = .dangerous
        }
    }

    var label: String {
        switch self {
        case .quiet: "Quiet"
        case .moderate: "Moderate"
        case .elevated: "Elevated"
        case .loud: "Loud"
        case .dangerous: "Dangerous"
        }
    }

    /// A short guidance string shown alongside the live meter.
    var guidance: String {
        switch self {
        case .quiet: "A calm, comfortable environment."
        case .moderate: "Comfortable for extended periods."
        case .elevated: "Prolonged exposure may cause fatigue."
        case .loud: "Extended exposure can affect hearing."
        case .dangerous: "Limit exposure to protect your hearing."
        }
    }

    var color: Color {
        switch self {
        case .quiet: Color(red: 0.30, green: 0.78, blue: 0.47)
        case .moderate: Color(red: 0.35, green: 0.82, blue: 0.55)
        case .elevated: Color(red: 0.98, green: 0.80, blue: 0.28)
        case .loud: Color(red: 0.98, green: 0.58, blue: 0.24)
        case .dangerous: Color(red: 0.94, green: 0.30, blue: 0.30)
        }
    }

    var symbolName: String {
        switch self {
        case .quiet: "speaker.wave.1"
        case .moderate: "speaker.wave.2"
        case .elevated: "speaker.wave.2.fill"
        case .loud: "speaker.wave.3"
        case .dangerous: "speaker.wave.3.fill"
        }
    }
}
