import SwiftUI
import AppKit

/// A banner shown when microphone access is unavailable, guiding the user to
/// grant permission. Gracefully handles denied/undetermined states.
struct PermissionBanner: View {
    @Environment(NoiseMonitor.self) private var monitor

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: "mic.slash.fill")
                .font(.title2)
                .foregroundStyle(.orange)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.headline)
                Text(message)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            action
        }
        .padding(16)
        .background(.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(.orange.opacity(0.3), lineWidth: 1)
        )
    }

    private var title: String {
        switch monitor.permission {
        case .denied, .restricted: "Microphone Access Denied"
        default: "Microphone Access Needed"
        }
    }

    private var message: String {
        switch monitor.permission {
        case .denied, .restricted:
            "Enable microphone access in System Settings to measure ambient noise."
        default:
            "DecibelBar needs the microphone to estimate ambient sound levels."
        }
    }

    @ViewBuilder
    private var action: some View {
        switch monitor.permission {
        case .denied, .restricted:
            Button("Open System Settings") { openPrivacySettings() }
                .buttonStyle(.borderedProminent)
        default:
            Button("Grant Access") {
                Task { await monitor.retryAfterPermissionChange() }
            }
            .buttonStyle(.borderedProminent)
        }
    }

    private func openPrivacySettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Microphone") {
            NSWorkspace.shared.open(url)
        }
    }
}
