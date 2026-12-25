import SwiftUI

#if !TESTING
@main struct RoastBridgeApp: App {
    @StateObject private var bridge = Bridge()
    @StateObject private var support = SupportReminders()
    var body: some Scene {
        Window("RoastBridge", id: "main") {
            ContentView(bridge: bridge, support: support)
                .onDisappear { if bridge.busy { bridge.stop("Window closed.") } }
                .onReceive(NotificationCenter.default.publisher(for: NSApplication.willTerminateNotification)) { _ in
                    if bridge.busy { bridge.stop("Application closed.") }
                }
        }.windowResizability(.contentSize)
    }
}
#endif
