import SwiftUI

@main struct WindowTests {
    @MainActor static func main() {
        _ = NSApplication.shared
        let bridge = Bridge()
        let content = ContentView(bridge: bridge, support: SupportReminders(profile: nil))
        let window = NSWindow(contentViewController: NSHostingController(rootView: content.fittingWindow()))
        window.setContentSize(NSSize(width: 800, height: 700))
        func measure() -> CGFloat {
            RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.3))
            let size = window.contentRect(forFrameRect: window.frame).size
            print(size)
            precondition(!window.styleMask.contains(.resizable))
            precondition(size.width == 570)
            return size.height
        }
        let initial = measure()
        bridge.tracing = true
        let expanded = measure()
        precondition(expanded > initial)
        bridge.live = true
        precondition(measure() > expanded)
        bridge.live = false
        bridge.tracing = false
        precondition(measure() == initial)
        print("PASS: fixed window and automatic height")
    }
}
