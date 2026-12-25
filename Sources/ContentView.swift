import SwiftUI
import AppKit

private let copper = Color(red: 0.76, green: 0.33, blue: 0.12)

struct ContentView: View {
    @ObservedObject var bridge: Bridge
    @ObservedObject var support: SupportReminders
    private static let visibleTraceRows = 30
    private static let copyFeedbackDuration: TimeInterval = 1.5
    private static let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "dev"
    @State private var confirm = false
    @State private var copied = false

    private var sessionButtonTitle: String {
        if bridge.live { return bridge.busy ? "Disconnect" : "Connect…" }
        return bridge.busy ? "Stop simulator" : "Start simulator"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 12) {
                Image(systemName: "waveform.path.ecg").font(.title).foregroundStyle(.white)
                    .frame(width: 46, height: 46).background(copper, in: RoundedRectangle(cornerRadius: 13))
                VStack(alignment: .leading, spacing: 3) {
                    Text("RoastBridge").font(.title2.bold())
                    Text("Serial bridge for macOS  ·  \(Self.version) alpha").foregroundStyle(.secondary)
                }
                Spacer()
                Circle().fill(bridge.busy ? Color.green : Color.secondary).frame(width: 8, height: 8)
                Text(bridge.status).fontWeight(.medium)
            }
            Picker("Mode", selection: $bridge.live) {
                Text("Simulator").tag(false)
                Text("Bluetooth  ·  Experimental").tag(true)
            }.labelsHidden().pickerStyle(.segmented).disabled(bridge.busy)
            if bridge.live {
                HStack {
                    Picker("Roaster", selection: $bridge.selected) {
                        Text("Choose paired device").tag("")
                        ForEach(bridge.devices) { device in
                            Text("\(device.name)  ·  \(device.id)").tag(device.id)
                        }
                    }
                    Button("Refresh") { bridge.refresh() }
                }.disabled(bridge.busy)
                Text("Each ON may start heating or drum movement. Stay at the roaster. Stop at the panel before OFF. Port stays armed for \(Bridge.armedSeconds) s after OFF.").foregroundStyle(.orange).fixedSize(horizontal: false, vertical: true)
            } else {
                Label("Simulated TC4 temperatures. No Bluetooth connection.", systemImage: "testtube.2")
                    .foregroundStyle(.secondary)
            }
            Divider()
            HStack {
                Text("Artisan port").font(.headline)
                Spacer()
                Button(copied ? "Copied" : "Copy path") {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(bridge.path, forType: .string)
                    copied = true
                    DispatchQueue.main.asyncAfter(deadline: .now() + Self.copyFeedbackDuration) { copied = false }
                }.disabled(bridge.path.isEmpty)
            }
            VStack(alignment: .leading, spacing: 6) {
                Text(bridge.path.isEmpty ? "Start a session to create the port." : bridge.path)
                    .font(.system(.body, design: .monospaced)).textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading).padding(10)
                    .background(.quaternary, in: RoundedRectangle(cornerRadius: 8))
                Text("In Artisan, paste into **Config → Port → ET/BT → Comm Port**.")
                    .font(.callout).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            HStack {
                Text("From client  \(bridge.tx) B    To client  \(bridge.rx) B").monospacedDigit().foregroundStyle(.secondary)
                Spacer()
                Button(sessionButtonTitle) {
                    if bridge.busy { bridge.stop("Disconnected by user.") }
                    else if bridge.live { confirm = true }
                    else { bridge.start() }
                }.disabled(!bridge.busy && bridge.live && bridge.target == nil)
                    .buttonStyle(.borderedProminent).tint(bridge.busy ? .red : copper).controlSize(.large)
            }
            if bridge.live {
                Text("Disconnect only closes the link. It does not shut off heat.").fontWeight(.semibold)
            }
            Divider()
            HStack {
                Toggle("Log serial data", isOn: $bridge.tracing)
                Spacer()
                Button("Copy log") {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(bridge.trace.joined(separator: "\n"), forType: .string)
                }.disabled(bridge.trace.isEmpty)
                Button("Clear") { bridge.trace.removeAll() }.disabled(bridge.trace.isEmpty)
            }
            if bridge.tracing {
                ScrollView {
                    Text(bridge.trace.suffix(Self.visibleTraceRows).reversed().joined(separator: "\n"))
                        .font(.system(.caption, design: .monospaced)).textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }.frame(height: 90)
            }
            HStack {
                Text("Activity").font(.headline)
                Spacer()
                CoffeeButton(url: support.url)
            }
            ScrollView {
                Text(bridge.events.joined(separator: "\n")).font(.system(.caption, design: .monospaced))
                    .lineSpacing(5).textSelection(.enabled).frame(maxWidth: .infinity, alignment: .leading)
            }.frame(height: 110)
        }
        .padding(24).frame(width: 570)
        .onAppear { support.onLaunch() }
        .sheet(isPresented: $support.isPresented) {
            SupportPopup(support: support)
        }
        .onChange(of: bridge.live) { _, live in
            bridge.status = "Ready"
            bridge.tx = 0; bridge.rx = 0
            if live { bridge.refresh() } else { bridge.log("Simulator selected.") }
        }
        .alert("Arm port for \(bridge.target?.name ?? "roaster")?", isPresented: $confirm) {
            Button("Cancel", role: .cancel) {}
            Button("Arm port", role: .destructive) { bridge.start() }
        } message: {
            Text("Any client sending data can start heating, including after OFF. Confirm the roaster is cold, supervised and idle. Close other clients. Disconnect to disarm. No emergency stop.")
        }
    }
}
