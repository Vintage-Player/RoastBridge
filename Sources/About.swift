import SwiftUI

@MainActor final class UpdateCheck: ObservableObject {
    @Published private(set) var checking = false
    @Published private(set) var message = "Includes alpha and beta releases."
    @Published private(set) var available: URL?

    func check() {
        guard !checking, let installed = ReleaseVersion(Project.installed) else { return }
        checking = true
        available = nil
        message = "Checking GitHub…"
        Task {
            defer { checking = false }
            do {
                let latest = try await GitHubReleases.fetch()
                if latest > installed {
                    message = "RoastBridge \(latest.tag) is available."
                    available = Project.releases.appendingPathComponent("tag").appendingPathComponent(latest.tag)
                } else {
                    message = "No newer release is available."
                }
            } catch {
                message = "Couldn’t check GitHub. Try again or open Releases."
            }
        }
    }
}

struct AboutView: View {
    @ObservedObject var updates: UpdateCheck


    var body: some View {
        VStack(spacing: 12) {
            Image(nsImage: NSApplication.shared.applicationIconImage).resizable().frame(width: 76, height: 76)
            Text("RoastBridge").font(.title.bold())
            Text("Version \(Project.installed)").foregroundStyle(.secondary)
            HStack {
                Link("Project on GitHub", destination: Project.homepage)
                Text("·")
                Link("User guide", destination: URL(string: "#user-guide", relativeTo: Project.homepage)!.absoluteURL)
                Text("·")
                Link("Releases", destination: Project.releases)
            }
            Divider()
            Text(updates.message).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
            if let url = updates.available {
                Link("View release on GitHub", destination: url)
            }
            Button("Check for Updates…") { updates.check() }.disabled(updates.checking)
        }.padding(24).frame(width: 380)
    }
}

@MainActor final class MontereyAbout: ObservableObject {
    private var window: NSWindow?

    func show(_ updates: UpdateCheck) {
        if window == nil {
            let view = NSHostingController(rootView: AboutView(updates: updates).fittingWindow())
            let panel = NSWindow(contentViewController: view)
            panel.title = "About RoastBridge"
            panel.isReleasedWhenClosed = false
            panel.center()
            window = panel
        }
        window?.makeKeyAndOrderFront(nil)
    }
}
