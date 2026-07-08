import Foundation

/// Coarse classification of an audio output device's transport, derived from
/// CoreAudio transport type and name heuristics.
enum AudioDeviceKind: String, CaseIterable, Codable, Sendable {
    case airPods
    case bluetoothHeadphones
    case bluetoothSpeaker
    case builtInSpeakers
    case studioDisplay
    case usb
    case hdmi
    case airPlay
    case headphones
    case unknown

    /// SF Symbol representing the device kind.
    var symbolName: String {
        switch self {
        case .airPods: "airpods"
        case .bluetoothHeadphones: "headphones"
        case .bluetoothSpeaker: "hifispeaker"
        case .builtInSpeakers: "laptopcomputer"
        case .studioDisplay: "display"
        case .usb: "cable.connector"
        case .hdmi: "tv"
        case .airPlay: "airplayaudio"
        case .headphones: "headphones"
        case .unknown: "speaker.wave.2"
        }
    }

    /// Human-friendly category label.
    var label: String {
        switch self {
        case .airPods: "AirPods"
        case .bluetoothHeadphones: "Bluetooth Headphones"
        case .bluetoothSpeaker: "Bluetooth Speaker"
        case .builtInSpeakers: "Built-in Speakers"
        case .studioDisplay: "Studio Display"
        case .usb: "USB Audio"
        case .hdmi: "HDMI"
        case .airPlay: "AirPlay"
        case .headphones: "Headphones"
        case .unknown: "Audio Device"
        }
    }
}

/// A snapshot of the currently active audio output device.
struct AudioDevice: Equatable, Sendable {
    var name: String
    var kind: AudioDeviceKind
    var transportDescription: String

    static let unknown = AudioDevice(
        name: "Unknown Device",
        kind: .unknown,
        transportDescription: "Unavailable"
    )
}
