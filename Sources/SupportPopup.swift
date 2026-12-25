import SwiftUI

struct CoffeeButton: View {
    let url: URL?

    var body: some View {
        Button {
            if let url { NSWorkspace.shared.open(url) }
        } label: {
            Label("Buy me a coffee", systemImage: "cup.and.saucer.fill")
                .font(.callout.weight(.semibold))
                .padding(.horizontal, 12).padding(.vertical, 6)
                .foregroundStyle(Color.black)
                .background(Color(red: 1, green: 0.86, blue: 0.27), in: Capsule())
        }
        .buttonStyle(.plain)
        .disabled(url == nil)
        .help(url?.absoluteString ?? "Support link unavailable")
    }
}

struct SupportPopup: View {
    @ObservedObject var support: SupportReminders

    var body: some View {
        VStack(spacing: 16) {
            Text("Enjoying RoastBridge?").font(.title2.bold())
            Text("A coffee helps support development and testing.")
                .multilineTextAlignment(.center)
            CoffeeButton(url: support.url)
            Divider()
            HStack {
                if support.canDisable {
                    Button("Don’t show again") { support.disableForever() }
                        .buttonStyle(.link)
                        .help("Turn off support reminders on this Mac permanently.")
                }
                Spacer()
                Button("I donated") { support.reportDonation() }
                    .help("Record a donation on this Mac and reduce reminders.")
                Button("Not now") { support.isPresented = false }
                    .keyboardShortcut(.cancelAction)
            }
        }
        .padding(24)
        .frame(width: 440)
    }
}
