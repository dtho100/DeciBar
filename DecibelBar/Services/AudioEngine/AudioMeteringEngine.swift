import Foundation
import AVFoundation
import Accelerate
import OSLog

/// Real-time microphone metering engine.
///
/// Taps the input node, computes RMS power per buffer with the Accelerate
/// framework, converts it to an estimated dB SPL value, and publishes smoothed
/// updates on a throttled cadence. All heavy DSP happens on the audio thread;
/// only lightweight, throttled values cross to the main actor.
///
/// Values are **estimates** of ambient loudness, not calibrated SPL readings.
final class AudioMeteringEngine: @unchecked Sendable {

    /// A throttled metering update delivered to observers.
    struct Sample: Sendable {
        let level: Double   // smoothed estimated dB
        let peak: Double    // instantaneous peak dB for this window
    }

    // MARK: Public callbacks (invoked on the main actor)

    var onSample: (@MainActor (Sample) -> Void)?
    var onError: (@MainActor (Error) -> Void)?

    // MARK: Private state

    private let engine = AVAudioEngine()
    private let logger = Logger(subsystem: AppInfo.subsystem, category: "AudioEngine")
    private let processingQueue = DispatchQueue(label: "com.decibelbar.audio.metering", qos: .userInitiated)

    /// Exponential smoothing factor for the displayed level (0–1, higher = snappier).
    private let smoothingFactor: Double = 0.2
    /// Minimum seconds between published samples, to cap UI churn.
    private let publishInterval: TimeInterval = 0.1

    /// Calibration offset mapping dBFS to an ambient dB SPL estimate.
    ///
    /// Built-in Mac microphones are AGC-managed and uncalibrated, so this maps
    /// the normalized full-scale RMS into a plausible ambient range. Chosen so
    /// a quiet room reads ~35–40 dB and normal speech ~60–65 dB.
    private let calibrationOffset: Double = 100.0

    private var smoothedLevel: Double = AppInfo.minDecibel
    private var lastPublish: Date = .distantPast
    private var isRunning = false
    private let stateLock = NSLock()

    // MARK: Lifecycle

    var running: Bool {
        stateLock.lock(); defer { stateLock.unlock() }
        return isRunning
    }

    /// Starts metering. Safe to call repeatedly; no-op if already running.
    func start() {
        stateLock.lock()
        guard !isRunning else { stateLock.unlock(); return }
        stateLock.unlock()

        processingQueue.async { [weak self] in
            self?.configureAndStart()
        }
    }

    /// Stops metering and removes the tap, releasing the microphone.
    func stop() {
        processingQueue.async { [weak self] in
            guard let self else { return }
            self.stateLock.lock()
            guard self.isRunning else { self.stateLock.unlock(); return }
            self.isRunning = false
            self.stateLock.unlock()

            self.engine.inputNode.removeTap(onBus: 0)
            self.engine.stop()
            self.logger.info("Metering stopped")
        }
    }

    // MARK: Setup

    private func configureAndStart() {
        let input = engine.inputNode
        let format = input.inputFormat(forBus: 0)

        // Guard against invalid formats (e.g. no input available yet).
        guard format.sampleRate > 0, format.channelCount > 0 else {
            deliverError(MeteringError.noInputAvailable)
            return
        }

        input.removeTap(onBus: 0)
        input.installTap(onBus: 0, bufferSize: 4096, format: format) { [weak self] buffer, _ in
            self?.process(buffer: buffer)
        }

        engine.prepare()
        do {
            try engine.start()
            stateLock.lock(); isRunning = true; stateLock.unlock()
            logger.info("Metering started at \(format.sampleRate, privacy: .public) Hz")
        } catch {
            input.removeTap(onBus: 0)
            logger.error("Failed to start audio engine: \(error.localizedDescription)")
            deliverError(error)
        }
    }

    // MARK: DSP

    private func process(buffer: AVAudioPCMBuffer) {
        guard let channelData = buffer.floatChannelData else { return }
        let frameLength = Int(buffer.frameLength)
        guard frameLength > 0 else { return }

        let samples = channelData[0]

        // RMS via Accelerate for efficiency.
        var rms: Float = 0
        vDSP_rmsqv(samples, 1, &rms, vDSP_Length(frameLength))

        // Peak magnitude in the buffer.
        var peakMag: Float = 0
        vDSP_maxmgv(samples, 1, &peakMag, vDSP_Length(frameLength))

        let level = decibels(fromNormalized: Double(rms))
        let peak = decibels(fromNormalized: Double(peakMag))

        // Exponential smoothing on the display level.
        smoothedLevel = smoothedLevel + smoothingFactor * (level - smoothedLevel)

        let now = Date()
        guard now.timeIntervalSince(lastPublish) >= publishInterval else { return }
        lastPublish = now

        let sample = Sample(
            level: smoothedLevel.clamped(to: AppInfo.minDecibel...AppInfo.maxDecibel),
            peak: peak.clamped(to: AppInfo.minDecibel...AppInfo.maxDecibel)
        )
        if let onSample {
            Task { @MainActor in onSample(sample) }
        }
    }

    /// Converts a normalized (0–1) amplitude to an estimated ambient dB value.
    private func decibels(fromNormalized amplitude: Double) -> Double {
        // Floor to avoid log(0); -80 dBFS is effectively silence.
        let dbfs = 20 * log10(max(amplitude, 1e-7))
        return (dbfs + calibrationOffset).clamped(to: AppInfo.minDecibel...AppInfo.maxDecibel)
    }

    private func deliverError(_ error: Error) {
        if let onError {
            Task { @MainActor in onError(error) }
        }
    }

    enum MeteringError: LocalizedError {
        case noInputAvailable

        var errorDescription: String? {
            switch self {
            case .noInputAvailable:
                "No audio input device is available for metering."
            }
        }
    }
}
