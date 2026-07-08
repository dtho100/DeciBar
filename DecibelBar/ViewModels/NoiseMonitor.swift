import Foundation
import SwiftUI
import Observation
import OSLog

/// The central coordinator that owns the live monitoring pipeline.
///
/// Responsibilities:
/// - Drives the `AudioMeteringEngine` and applies live smoothing/peak tracking.
/// - Observes the default output device via `AudioDeviceMonitor`.
/// - Persists throttled readings to `ReadingStore` on the sampling interval.
/// - Runs threshold warning evaluation through `NotificationManager`.
/// - Publishes observable live state for the menu bar and dashboard.
///
/// It is a `@MainActor` `@Observable` object so SwiftUI views bind directly to
/// its published properties while background work stays off the main thread.
@MainActor
@Observable
final class NoiseMonitor {

    // MARK: Live published state

    /// Current smoothed estimated level, in dB.
    private(set) var currentLevel: Double = AppInfo.minDecibel
    /// Rolling peak for the current session, in dB.
    private(set) var sessionPeak: Double = AppInfo.minDecibel
    /// The most recent instantaneous peak, in dB.
    private(set) var instantaneousPeak: Double = AppInfo.minDecibel
    /// The active output device.
    private(set) var device: AudioDevice = .unknown
    /// Continuous seconds spent above the warning threshold.
    private(set) var exposureSeconds: TimeInterval = 0
    /// Microphone authorization status.
    private(set) var permission: MicrophonePermission.Status = MicrophonePermission.current
    /// Whether metering is actively running.
    private(set) var isMonitoring = false
    /// Most recent metering error message, if any.
    private(set) var lastErrorMessage: String?

    /// Current loudness zone derived from the live level.
    var zone: LoudnessZone { LoudnessZone(decibel: currentLevel) }

    /// Whether the live level currently exceeds the warning threshold.
    var isAboveThreshold: Bool { currentLevel >= settings.warningThreshold.value }

    // MARK: Dependencies

    private let settings: SettingsStore
    private let engine = AudioMeteringEngine()
    private let deviceMonitor = AudioDeviceMonitor()
    private let notifications = NotificationManager()
    private let store: ReadingStore
    private let logger = Logger(subsystem: AppInfo.subsystem, category: "NoiseMonitor")

    private var loggingTask: Task<Void, Never>?
    private var pruneTask: Task<Void, Never>?

    // MARK: Init

    init(settings: SettingsStore? = nil, store: ReadingStore) {
        self.settings = settings ?? .shared
        self.store = store
        configureCallbacks()
    }

    private func configureCallbacks() {
        engine.onSample = { [weak self] sample in
            self?.handle(sample: sample)
        }
        engine.onError = { [weak self] error in
            self?.lastErrorMessage = error.localizedDescription
            self?.logger.error("Metering error: \(error.localizedDescription)")
        }
        deviceMonitor.onDeviceChange = { [weak self] device in
            self?.device = device
        }
    }

    // MARK: Lifecycle

    /// Requests permissions and starts the full monitoring pipeline.
    func start() async {
        deviceMonitor.start()
        device = deviceMonitor.device

        await notifications.requestAuthorizationIfNeeded()

        permission = await MicrophonePermission.request()
        guard permission == .authorized else {
            logger.notice("Microphone not authorized; monitoring paused.")
            return
        }

        engine.start()
        isMonitoring = true
        startLoggingLoop()
        scheduleInitialPrune()
    }

    /// Stops metering and background loops, releasing the microphone.
    func stop() {
        engine.stop()
        deviceMonitor.stop()
        loggingTask?.cancel()
        loggingTask = nil
        pruneTask?.cancel()
        pruneTask = nil
        isMonitoring = false
    }

    /// Re-attempts start after a permission change (e.g. user granted access).
    func retryAfterPermissionChange() async {
        permission = MicrophonePermission.current
        if permission == .authorized && !isMonitoring {
            await start()
        }
    }

    /// Resets the session peak (e.g. from the dashboard).
    func resetSessionPeak() {
        sessionPeak = currentLevel
    }

    // MARK: Sample handling

    private func handle(sample: AudioMeteringEngine.Sample) {
        currentLevel = sample.level
        instantaneousPeak = sample.peak
        sessionPeak = max(sessionPeak, sample.peak)

        exposureSeconds = notifications.evaluate(
            level: sample.level,
            threshold: settings.warningThreshold.value,
            sustainSeconds: settings.warningSustainSeconds,
            cooldown: settings.notificationCooldown.seconds,
            enabled: settings.warningsEnabled,
            deviceName: device.name
        )
    }

    // MARK: Background logging

    private func startLoggingLoop() {
        loggingTask?.cancel()
        loggingTask = Task { [weak self] in
            guard let self else { return }
            while !Task.isCancelled {
                let interval = self.settings.samplingInterval.seconds
                try? await Task.sleep(for: .seconds(interval))
                guard !Task.isCancelled else { break }
                await self.persistCurrentReading()
            }
        }
    }

    private func persistCurrentReading() async {
        // Skip logging while not actively metering to avoid flat/idle noise.
        guard isMonitoring else { return }
        let level = currentLevel
        let peak = instantaneousPeak
        let deviceName = device.name
        let kind = device.kind

        await store.log(
            decibel: level,
            peak: peak,
            deviceName: deviceName,
            deviceKind: kind
        )
        // Reset instantaneous peak window after each persisted sample.
        instantaneousPeak = level
    }

    private func scheduleInitialPrune() {
        pruneTask?.cancel()
        pruneTask = Task { [weak self] in
            guard let self else { return }
            let days = self.settings.retentionPeriod.rawValue
            await self.store.prune(retentionDays: days)
        }
    }
}
