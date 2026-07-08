import SwiftUI
import SwiftData

/// The Settings window. A native `Form` grouping monitoring, warnings,
/// appearance, and data controls. Bindings write directly to `SettingsStore`.
struct SettingsView: View {
    @Environment(NoiseMonitor.self) private var monitor
    @Environment(SettingsStore.self) private var settings
    @Environment(\.modelContext) private var modelContext

    @State private var viewModel: SettingsViewModel?

    var body: some View {
        @Bindable var settings = settings

        Form {
            Section("Monitoring") {
                Picker("Sampling Interval", selection: $settings.samplingInterval) {
                    ForEach(SamplingInterval.allCases) { Text($0.label).tag($0) }
                }
                LabeledContent("Audio Output", value: monitor.device.name)
            }

            Section("Warnings") {
                Toggle("Loud Environment Alerts", isOn: $settings.warningsEnabled)
                Picker("Warning Threshold", selection: $settings.warningThreshold) {
                    ForEach(WarningThreshold.allCases) { Text($0.label).tag($0) }
                }
                .disabled(!settings.warningsEnabled)
                Picker("Notification Cooldown", selection: $settings.notificationCooldown) {
                    ForEach(NotificationCooldown.allCases) { Text($0.label).tag($0) }
                }
                .disabled(!settings.warningsEnabled)
            }

            Section("Menu Bar & Appearance") {
                Picker("Menu Bar Style", selection: $settings.menuBarStyle) {
                    ForEach(MenuBarStyle.allCases) { Text($0.label).tag($0) }
                }
                Picker("Appearance", selection: $settings.appearance) {
                    ForEach(AppearanceMode.allCases) { Text($0.label).tag($0) }
                }
            }

            Section("General") {
                Toggle("Launch at Login", isOn: $settings.launchAtLogin)
            }

            Section("Data") {
                Picker("Keep History", selection: $settings.retentionPeriod) {
                    ForEach(RetentionPeriod.allCases) { Text($0.label).tag($0) }
                }
                dataActions
            }

            Section {
                privacyFooter
            }
        }
        .formStyle(.grouped)
        .onAppear(perform: bootstrapViewModel)
        .fileExporter(
            isPresented: exporterBinding,
            document: viewModel?.exportDocument,
            contentType: .commaSeparatedText,
            defaultFilename: viewModel?.exportFilename ?? "DecibelBar-History.csv"
        ) { result in
            viewModel?.handleExportResult(result)
        }
        .confirmationDialog(
            "Delete all history?",
            isPresented: deleteBinding,
            titleVisibility: .visible
        ) {
            Button("Delete All History", role: .destructive) {
                Task { await viewModel?.deleteAll() }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This permanently removes all stored readings. This cannot be undone.")
        }
    }

    @ViewBuilder
    private var dataActions: some View {
        Button {
            Task { await viewModel?.prepareExport() }
        } label: {
            if viewModel?.isPreparingExport == true {
                HStack { ProgressView().controlSize(.small); Text("Preparing…") }
            } else {
                Label("Export History (CSV)", systemImage: "square.and.arrow.up")
            }
        }
        .disabled(viewModel?.isPreparingExport == true)

        Button(role: .destructive) {
            viewModel?.isConfirmingDelete = true
        } label: {
            Label("Delete All History", systemImage: "trash")
        }

        if let status = viewModel?.statusMessage {
            Text(status)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private var privacyFooter: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label("Privacy", systemImage: "lock.shield")
                .font(.subheadline.weight(.semibold))
            Text("Everything is processed locally on your Mac. Audio is never recorded, saved, or transmitted. No analytics, no tracking.")
                .font(.caption)
                .foregroundStyle(.secondary)
            Text("Estimated levels are ambient approximations, not calibrated SPL measurements.")
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
    }

    // MARK: Bindings & bootstrap

    private func bootstrapViewModel() {
        guard viewModel == nil else { return }
        let store = ReadingStore(modelContainer: modelContext.container)
        viewModel = SettingsViewModel(store: store)
    }

    private var exporterBinding: Binding<Bool> {
        Binding(
            get: { viewModel?.isExporting ?? false },
            set: { viewModel?.isExporting = $0 }
        )
    }

    private var deleteBinding: Binding<Bool> {
        Binding(
            get: { viewModel?.isConfirmingDelete ?? false },
            set: { viewModel?.isConfirmingDelete = $0 }
        )
    }
}
