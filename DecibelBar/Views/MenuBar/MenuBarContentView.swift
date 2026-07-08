import SwiftUI
import SwiftData

/// The menu bar popover content: live reading, today's stats, device, threshold,
/// and navigation actions. Uses `.menuBarExtraStyle(.window)` for a rich layout.
struct MenuBarContentView: View {
    @Environment(NoiseMonitor.self) private var monitor
    @Environment(SettingsStore.self) private var settings
    @Environment(WindowManager.self) private var windowManager
    @Environment(\.openWindow) private var openWindow

    @Query(sort: \NoiseReading.timestamp, order: .reverse) private var readings: [NoiseReading]

    private var today: DailySummary {
        SummaryCalculator.todaySummary(
            from: readings,
            threshold: settings.warningThreshold.value,
            minutesPerSample: SummaryCalculator.minutesPerSample(interval: settings.samplingInterval)
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            header
            liveMeter
            Divider()
            statsGrid
            Divider()
            deviceRow
            thresholdRow
            Divider()
            actions
        }
        .padding(16)
        .frame(width: 300)
    }

    private var header: some View {
        HStack {
            Label("DecibelBar", systemImage: "waveform")
                .font(.headline)
            Spacer()
            if !monitor.isMonitoring {
                Text(permissionText)
                    .font(.caption2)
                    .foregroundStyle(.orange)
            }
        }
    }

    private var liveMeter: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text(monitor.isMonitoring ? "\(Int(monitor.currentLevel.rounded()))" : "--")
                    .font(.system(size: 40, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .contentTransition(.numericText(value: monitor.currentLevel))
                Text("dB")
                    .font(.title3)
                    .foregroundStyle(.secondary)
                Spacer()
                Label(monitor.zone.label, systemImage: monitor.zone.symbolName)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(monitor.zone.color)
            }
            LevelBar(level: monitor.currentLevel, threshold: settings.warningThreshold.value)
        }
    }

    private var statsGrid: some View {
        HStack(spacing: 0) {
            miniStat("Average", value: today.hasData ? today.average.dBString : "--", icon: "chart.bar")
            Divider().frame(height: 32)
            miniStat("Peak", value: today.hasData ? today.peak.dBString : "--", icon: "arrow.up.right")
            Divider().frame(height: 32)
            miniStat("Above", value: Formatters.duration(minutes: today.exposureMinutes), icon: "exclamationmark.triangle")
        }
    }

    private func miniStat(_ title: String, value: String, icon: String) -> some View {
        VStack(spacing: 3) {
            Text(value)
                .font(.callout.weight(.semibold))
                .monospacedDigit()
            Text(title)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }

    private var deviceRow: some View {
        HStack {
            Label("Output", systemImage: monitor.device.kind.symbolName)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Spacer()
            Text(monitor.device.name)
                .font(.subheadline)
                .lineLimit(1)
        }
    }

    private var thresholdRow: some View {
        HStack {
            Label("Threshold", systemImage: "bell.badge")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Spacer()
            Text(settings.warningThreshold.label)
                .font(.subheadline)
                .foregroundStyle(monitor.isAboveThreshold ? .orange : .primary)
        }
    }

    private var actions: some View {
        VStack(spacing: 4) {
            menuButton("Open Dashboard", icon: "square.grid.2x2") {
                windowManager.open(WindowManager.dashboardID, using: openWindow)
            }
            menuButton("Settings…", icon: "gearshape") {
                windowManager.open(WindowManager.settingsID, using: openWindow)
            }
            menuButton("Quit DecibelBar", icon: "power") {
                NSApplication.shared.terminate(nil)
            }
        }
    }

    private func menuButton(_ title: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(.vertical, 5)
        .padding(.horizontal, 6)
        .background(.clear)
        .hoverHighlight()
    }

    private var permissionText: String {
        switch monitor.permission {
        case .denied, .restricted: "Mic access needed"
        case .undetermined: "Awaiting mic access"
        case .authorized: "Starting…"
        }
    }
}

/// Row hover highlight matching native menu affordances.
private struct HoverHighlight: ViewModifier {
    @State private var hovering = false
    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(hovering ? Color.accentColor.opacity(0.15) : .clear)
            )
            .onHover { hovering = $0 }
    }
}

private extension View {
    func hoverHighlight() -> some View { modifier(HoverHighlight()) }
}
