import SwiftUI
import SwiftData

/// App entry point.
///
/// DecibelBar runs as a menu bar extra (`LSUIElement`) with two auxiliary
/// windows: the Dashboard and Settings. The shared `NoiseMonitor` owns the live
/// monitoring pipeline and is injected into the environment for all views.
@main
struct DecibelBarApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    @State private var settings = SettingsStore.shared
    @State private var monitor: NoiseMonitor
    @State private var windowManager = WindowManager()

    private let container = PersistenceController.shared

    init() {
        let store = ReadingStore(modelContainer: PersistenceController.shared)
        _monitor = State(initialValue: NoiseMonitor(settings: .shared, store: store))
    }

    var body: some Scene {
        MenuBarExtra {
            MenuBarContentView()
                .environment(monitor)
                .environment(settings)
                .environment(windowManager)
                .modelContainer(container)
        } label: {
            MenuBarLabel()
                .environment(monitor)
                .environment(settings)
        }
        .menuBarExtraStyle(.window)

        Window("Dashboard", id: WindowManager.dashboardID) {
            DashboardView()
                .environment(monitor)
                .environment(settings)
                .environment(windowManager)
                .modelContainer(container)
                .frame(minWidth: 900, minHeight: 680)
                .preferredColorScheme(settings.preferredColorScheme)
        }
        .windowResizability(.contentMinSize)
        .defaultSize(width: 980, height: 760)

        Window("Settings", id: WindowManager.settingsID) {
            SettingsView()
                .environment(monitor)
                .environment(settings)
                .modelContainer(container)
                .frame(width: 520, height: 620)
                .preferredColorScheme(settings.preferredColorScheme)
        }
        .windowResizability(.contentSize)
    }
}
