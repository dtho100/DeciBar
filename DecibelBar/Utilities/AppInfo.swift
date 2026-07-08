import Foundation

/// Shared app metadata and constants.
enum AppInfo {
    static let subsystem = "com.decibar.app"
    static let displayName = "DeciBar"

    /// Minimum representable level on the meter, in dB.
    static let minDecibel: Double = 30
    /// Maximum representable level on the meter, in dB.
    static let maxDecibel: Double = 110
}

extension Double {
    /// Formats a decibel value as a whole number with a "dB" suffix.
    var dBString: String {
        "\(Int(rounded())) dB"
    }

    /// Clamps the value to the given closed range.
    func clamped(to range: ClosedRange<Double>) -> Double {
        min(max(self, range.lowerBound), range.upperBound)
    }
}

extension Date {
    /// Start of the day in the current calendar.
    var startOfDay: Date {
        Calendar.current.startOfDay(for: self)
    }
}
