import SwiftUI

#if !TESTING
@main struct RoastBridgeApp: App {
    @StateObject private var bridge = Bridge()
    @StateObject private var support = SupportReminders()
    @StateObject private var updates = UpdateCheck()
    @StateObject private var about = MontereyAbout()

    private var mainContent: some View {
        ContentView(bridge: bridge, support: support)
            .onDisappear { if bridge.busy { bridge.stop("Window closed.") } }
            .onReceive(NotificationCenter.default.publisher(for: NSApplication.willTerminateNotification)) { _ in
                if bridge.busy { bridge.stop("Application closed.") }
            }
    }

    var body: some Scene {
        WindowGroup("RoastBridge") { mainContent.fittingWindow() }
            .commands {
                CommandGroup(replacing: .newItem) {}
                CommandGroup(replacing: .appInfo) {
                    Button("About RoastBridge") { about.show(updates) }
                    Button("Check for Updates…") {
                        about.show(updates)
                        updates.check()
                    }.disabled(updates.checking)
                }
            }
    }
}
#endif
