import SwiftUI
import SwiftData

/// The primary dashboard window: a scrollable, sectioned layout with the live
/// meter, today's stats, weekly history, device statistics, heatmap, and
/// timeline. Data comes from a single `@Query`, aggregated by
/// `DashboardViewModel`.
struct DashboardView: View {
    @Environment(NoiseMonitor.self) private var monitor
    @Environment(SettingsStore.self) private var settings
    @Environment(WindowManager.self) private var windowManager
    @Environment(\.openWindow) private var openWindow

    @Query(sort: \NoiseReading.timestamp, order: .reverse) private var readings: [NoiseReading]

    @State private var viewModel = DashboardViewModel()

    private let columns = [GridItem(.adaptive(minimum: 240, maximum: 400), spacing: 16)]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                if monitor.permission != .authorized {
                    PermissionBanner()
                }

                liveSection
                todaySection
                weeklySection
                devicesSection
                heatmapSection
                timelineSection
                footer
            }
            .padding(24)
        }
        .background(.background)
        .navigationTitle("DecibelBar")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    windowManager.open(WindowManager.settingsID, using: openWindow)
                } label: {
                    Label("Settings", systemImage: "gearshape")
                }
            }
        }
    }

    // MARK: Sections

    private var liveSection: some View {
        HStack(alignment: .center, spacing: 24) {
            CircularGauge(
                level: monitor.currentLevel,
                peak: monitor.sessionPeak,
                threshold: settings.warningThreshold.value,
                zone: monitor.zone
            )
            .frame(width: 260, height: 260)

            VStack(alignment: .leading, spacing: 16) {
                Text(monitor.zone.guidance)
                    .font(.title3.weight(.medium))
                    .foregroundStyle(.primary)
                    .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: 12) {
                    inlineStat("Session Peak", value: monitor.sessionPeak.dBString, icon: "arrow.up.right", tint: LoudnessZone.loud.color)
                    inlineStat("Threshold", value: settings.warningThreshold.label, icon: "bell.badge", tint: .accentColor)
                }

                if monitor.exposureSeconds > 0 {
                    Label("Above threshold for \(Int(monitor.exposureSeconds))s", systemImage: "exclamationmark.triangle.fill")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.orange)
                }

                DeviceBadge(device: monitor.device)

                Button {
                    monitor.resetSessionPeak()
                } label: {
                    Label("Reset Peak", systemImage: "arrow.counterclockwise")
                }
                .buttonStyle(.bordered)
                .controlSize(.small)

                Text("Values are ambient estimates, not calibrated SPL measurements.")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
            Spacer()
        }
        .padding(24)
        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private func inlineStat(_ title: String, value: String, icon: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Label(title, systemImage: icon)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.title3.weight(.semibold))
                .monospacedDigit()
        }
        .padding(12)
        .frame(minWidth: 120, alignment: .leading)
        .background(.background, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private var todaySection: some View {
        let today = viewModel.today(from: readings)
        return SectionCard(title: "Today", subtitle: "Your noise exposure so far today", systemImage: "sun.max") {
            HStack(spacing: 16) {
                StatCard(title: "Average", value: today.hasData ? today.average.dBString : "--", systemImage: "chart.bar.fill", tint: .accentColor)
                StatCard(title: "Peak", value: today.hasData ? today.peak.dBString : "--", systemImage: "arrow.up.right.circle.fill", tint: LoudnessZone.loud.color)
                StatCard(title: "Above Threshold", value: Formatters.duration(minutes: today.exposureMinutes), systemImage: "exclamationmark.triangle.fill", tint: LoudnessZone.dangerous.color, caption: "at \(settings.warningThreshold.label)")
            }
        }
    }

    private var weeklySection: some View {
        SectionCard(title: "Weekly History", subtitle: "Daily averages and peaks", systemImage: "calendar") {
            WeeklyHistoryChart(summaries: viewModel.weekly(from: readings))
        }
    }

    private var devicesSection: some View {
        let devices = viewModel.devices(from: readings)
        return SectionCard(title: "Devices", subtitle: "Exposure by output device", systemImage: "hifispeaker.and.homepod") {
            if devices.isEmpty {
                EmptyStateView(title: "No device data yet", message: "Statistics appear as readings are collected across your audio devices.", systemImage: "hifispeaker")
            } else {
                LazyVGrid(columns: columns, spacing: 16) {
                    ForEach(devices) { DeviceStatCard(summary: $0) }
                }
                if devices.count > 1 {
                    Divider().padding(.vertical, 4)
                    DeviceComparisonChart(devices: devices)
                }
            }
        }
    }

    private var heatmapSection: some View {
        SectionCard(title: "Weekly Heatmap", subtitle: "When your environment is loudest", systemImage: "square.grid.3x3.fill") {
            WeeklyHeatmap(cells: viewModel.heatmap(from: readings))
        }
    }

    private var timelineSection: some View {
        SectionCard(title: "Timeline", subtitle: "Today's noise levels hour by hour", systemImage: "waveform.path.ecg") {
            TimelineChart(
                points: viewModel.timeline(from: readings),
                deviceChanges: viewModel.deviceChanges(from: readings)
            )
        }
    }

    private var footer: some View {
        Text("All processing happens on your Mac. Nothing is recorded or uploaded.")
            .font(.caption)
            .foregroundStyle(.tertiary)
            .frame(maxWidth: .infinity, alignment: .center)
            .padding(.top, 4)
    }
}
