import Foundation
import AVFoundation
import OSLog

/// Handles microphone authorization using AVFoundation, exposing an async API
/// and a current status suitable for driving permission-aware UI.
enum MicrophonePermission {
    private static let logger = Logger(subsystem: AppInfo.subsystem, category: "Permission")

    enum Status: Sendable {
        case authorized
        case denied
        case undetermined
        case restricted

        init(_ status: AVAuthorizationStatus) {
            switch status {
            case .authorized: self = .authorized
            case .denied: self = .denied
            case .restricted: self = .restricted
            case .notDetermined: self = .undetermined
            @unknown default: self = .denied
            }
        }
    }

    /// The current authorization status without prompting.
    static var current: Status {
        Status(AVCaptureDevice.authorizationStatus(for: .audio))
    }

    /// Requests access if undetermined; returns the resolved status.
    ///
    /// Permission is only requested lazily, honoring the privacy requirement to
    /// prompt "only when needed".
    static func request() async -> Status {
        let status = AVCaptureDevice.authorizationStatus(for: .audio)
        switch status {
        case .authorized:
            return .authorized
        case .notDetermined:
            let granted = await AVCaptureDevice.requestAccess(for: .audio)
            logger.info("Microphone access granted: \(granted, privacy: .public)")
            return granted ? .authorized : .denied
        default:
            return Status(status)
        }
    }
}
