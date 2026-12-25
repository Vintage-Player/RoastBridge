import SwiftUI

extension View {
    // Monterey lacks Scene.windowResizability. Measure the actual content, even
    // when macOS restores a larger frame from a previous launch.
    func fittingWindow() -> some View {
        fixedSize().background(GeometryReader { geometry in
            WindowSizing(size: geometry.size)
        })
    }
}

private struct WindowSizing: NSViewRepresentable {
    let size: CGSize

    func makeNSView(context: Context) -> Observer { Observer() }

    func updateNSView(_ view: Observer, context: Context) {
        view.contentSize = size
    }

    final class Observer: NSView {
        var contentSize = CGSize.zero {
            didSet { if contentSize != oldValue { scheduleFit() } }
        }

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            scheduleFit()
        }

        private func scheduleFit() {
            // Change the frame outside SwiftUI's layout pass.
            DispatchQueue.main.async { [weak self] in self?.fit() }
        }

        private func fit() {
            guard let window, contentSize.width > 0, contentSize.height > 0 else { return }
            if window.styleMask.contains(.resizable) {
                window.styleMask.remove(.resizable)
            }
            window.standardWindowButton(.zoomButton)?.isEnabled = false
            let rect = NSRect(origin: .zero, size: contentSize).integral
            let size = window.frameRect(forContentRect: rect).size
            let current = window.frame
            guard current.size != size else { return }
            let frame = NSRect(x: current.midX - size.width / 2, y: current.maxY - size.height,
                               width: size.width, height: size.height)
            window.setFrame(frame, display: true)
        }
    }
}
