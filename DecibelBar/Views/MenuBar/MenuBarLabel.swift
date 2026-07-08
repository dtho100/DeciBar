import SwiftUI

/// The menu bar title view. Renders one of three styles based on user
/// preference: icon+level, level only, or icon only.
struct MenuBarLabel: View {
    @Environment(NoiseMonitor.self) private var monitor
    @Environment(SettingsStore.self) private var settings

    var body: some View {
        content
            .task {
                // Start the monitoring pipeline once at launch. `start()` is
                // idempotent, so a re-run after a permission change is safe.
                if !monitor.isMonitoring {
                    await monitor.start()
                }
            }
    }

    @ViewBuilder
    private var content: some View {
        switch settings.menuBarStyle {
        case .iconAndValue:
            HStack(spacing: 3) {
                Image(systemName: symbol)
                Text(levelText)
                    .monospacedDigit()
            }
        case .valueOnly:
            Text(levelText)
                .monospacedDigit()
        case .iconOnly:
            Image(systemName: symbol)
        }
    }

    private var levelText: String {
        monitor.isMonitoring ? "\(Int(monitor.currentLevel.rounded())) dB" : "-- dB"
    }

    private var symbol: String {
        monitor.isMonitoring ? monitor.zone.symbolName : "speaker.slash"
    }
}
