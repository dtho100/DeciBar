import Foundation
import CoreAudio
import AudioToolbox
import OSLog

/// Observes the system default audio **output** device via CoreAudio and
/// publishes changes. Also classifies the device transport into a friendly
/// `AudioDeviceKind`. Every stored reading is tagged with the active device.
final class AudioDeviceMonitor: @unchecked Sendable {

    /// Invoked on the main actor whenever the default output device changes.
    var onDeviceChange: (@MainActor (AudioDevice) -> Void)?

    private let logger = Logger(subsystem: AppInfo.subsystem, category: "DeviceMonitor")
    private let queue = DispatchQueue(label: "com.decibelbar.deviceMonitor", qos: .utility)

    private var currentDevice = AudioDevice.unknown
    private let lock = NSLock()

    private var listenerBlock: AudioObjectPropertyListenerBlock?

    private var defaultOutputAddress = AudioObjectPropertyAddress(
        mSelector: kAudioHardwarePropertyDefaultOutputDevice,
        mScope: kAudioObjectPropertyScopeGlobal,
        mElement: kAudioObjectPropertyElementMain
    )

    /// The most recently detected device.
    var device: AudioDevice {
        lock.lock(); defer { lock.unlock() }
        return currentDevice
    }

    // MARK: Lifecycle

    /// Begins observing device changes and performs an initial read.
    func start() {
        let block: AudioObjectPropertyListenerBlock = { [weak self] _, _ in
            self?.refresh()
        }
        listenerBlock = block

        AudioObjectAddPropertyListenerBlock(
            AudioObjectID(kAudioObjectSystemObject),
            &defaultOutputAddress,
            queue,
            block
        )
        refresh()
    }

    /// Stops observing device changes.
    func stop() {
        guard let block = listenerBlock else { return }
        AudioObjectRemovePropertyListenerBlock(
            AudioObjectID(kAudioObjectSystemObject),
            &defaultOutputAddress,
            queue,
            block
        )
        listenerBlock = nil
    }

    // MARK: Reading

    private func refresh() {
        let device = Self.resolveDefaultOutputDevice()
        lock.lock()
        let changed = device != currentDevice
        currentDevice = device
        lock.unlock()

        guard changed else { return }
        logger.info("Default output device: \(device.name, privacy: .public) [\(device.transportDescription, privacy: .public)]")
        if let onDeviceChange {
            Task { @MainActor in onDeviceChange(device) }
        }
    }

    // MARK: CoreAudio helpers

    private static func resolveDefaultOutputDevice() -> AudioDevice {
        guard let deviceID = defaultOutputDeviceID() else { return .unknown }
        let name = deviceName(deviceID) ?? "Audio Device"
        let transport = transportType(deviceID)
        let kind = classify(name: name, transport: transport)
        return AudioDevice(
            name: name,
            kind: kind,
            transportDescription: transportDescription(transport)
        )
    }

    private static func defaultOutputDeviceID() -> AudioDeviceID? {
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDefaultOutputDevice,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        var deviceID = AudioDeviceID(0)
        var size = UInt32(MemoryLayout<AudioDeviceID>.size)
        let status = AudioObjectGetPropertyData(
            AudioObjectID(kAudioObjectSystemObject),
            &address, 0, nil, &size, &deviceID
        )
        return status == noErr && deviceID != 0 ? deviceID : nil
    }

    private static func deviceName(_ deviceID: AudioDeviceID) -> String? {
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioObjectPropertyName,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        var name: CFString = "" as CFString
        var size = UInt32(MemoryLayout<CFString>.size)
        let status = withUnsafeMutablePointer(to: &name) { ptr in
            AudioObjectGetPropertyData(deviceID, &address, 0, nil, &size, ptr)
        }
        return status == noErr ? (name as String) : nil
    }

    private static func transportType(_ deviceID: AudioDeviceID) -> UInt32 {
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyTransportType,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        var transport = UInt32(0)
        var size = UInt32(MemoryLayout<UInt32>.size)
        AudioObjectGetPropertyData(deviceID, &address, 0, nil, &size, &transport)
        return transport
    }

    /// Combines transport type with name heuristics to classify the device.
    private static func classify(name: String, transport: UInt32) -> AudioDeviceKind {
        let lowered = name.lowercased()

        if lowered.contains("airpods") { return .airPods }
        if lowered.contains("studio display") || lowered.contains("pro display") { return .studioDisplay }

        switch transport {
        case kAudioDeviceTransportTypeBuiltIn:
            return .builtInSpeakers
        case kAudioDeviceTransportTypeBluetooth, kAudioDeviceTransportTypeBluetoothLE:
            if lowered.contains("headphone") || lowered.contains("buds")
                || lowered.contains("beats") || lowered.contains("wh-") || lowered.contains("wf-") {
                return .bluetoothHeadphones
            }
            return .bluetoothSpeaker
        case kAudioDeviceTransportTypeUSB:
            return .usb
        case kAudioDeviceTransportTypeHDMI, kAudioDeviceTransportTypeDisplayPort:
            return lowered.contains("display") ? .studioDisplay : .hdmi
        case kAudioDeviceTransportTypeAirPlay:
            return .airPlay
        case kAudioDeviceTransportTypeVirtual, kAudioDeviceTransportTypeAggregate:
            return .unknown
        default:
            if lowered.contains("headphone") { return .headphones }
            return .unknown
        }
    }

    private static func transportDescription(_ transport: UInt32) -> String {
        switch transport {
        case kAudioDeviceTransportTypeBuiltIn: "Built-in"
        case kAudioDeviceTransportTypeBluetooth, kAudioDeviceTransportTypeBluetoothLE: "Bluetooth"
        case kAudioDeviceTransportTypeUSB: "USB"
        case kAudioDeviceTransportTypeHDMI: "HDMI"
        case kAudioDeviceTransportTypeDisplayPort: "DisplayPort"
        case kAudioDeviceTransportTypeAirPlay: "AirPlay"
        case kAudioDeviceTransportTypeThunderbolt: "Thunderbolt"
        case kAudioDeviceTransportTypeVirtual: "Virtual"
        case kAudioDeviceTransportTypeAggregate: "Aggregate"
        default: "Audio"
        }
    }
}
