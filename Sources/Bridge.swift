import Foundation
import Combine

@MainActor final class Bridge: ObservableObject {
    static let armedSeconds = 90
    private static let pollInterval: TimeInterval = 0.015
    private static let traceLimit = 500
    private static let activityLimit = 20

    @Published var live = false
    @Published var devices: [Roaster] = []
    @Published var selected = ""
    @Published var status = "Ready"
    @Published var path = ""
    @Published var events = ["Simulator selected. Bluetooth is idle."]
    @Published var tracing = false
    @Published var trace: [String] = []

    private func record(_ direction: String, _ bytes: Data) {
        guard tracing, !bytes.isEmpty else { return }
        let payload = bytes.map { byte -> String in
            switch byte {
            case 10: return #"\n"#
            case 13: return #"\r"#
            case 92: return #"\\"#
            case 32...126: return String(UnicodeScalar(byte))
            default: return String(format: "\\x%02X", byte)
            }
        }.joined()
        let stamp = Date().ISO8601Format(Date.ISO8601FormatStyle(includingFractionalSeconds: true))
        if trace.count >= Self.traceLimit { trace.removeFirst() }
        trace.append("\(stamp)  \(direction)  \(payload)")
    }

    @Published var tx = 0
    @Published var rx = 0
    @Published var busy = false
    #if TESTING
    let testRoot = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    #endif
    private var port: Port?
    private var radio: Radio?
    private var timer: Timer?
    private var sim = Simulator()
    private var client = false
    private var waitingSince = 0.0
    var target: Roaster? { devices.first { $0.id == selected } }

    func log(_ text: String) {
        let stamp = Date().formatted(date: .omitted, time: .standard)
        events = Array((["\(stamp)   " + text] + events).prefix(Self.activityLimit))
    }

    func refresh() {
        guard !busy else { return }
        devices = Roaster.paired()
        selected = ""
        log(devices.isEmpty ? "No paired devices with a unique serial channel." : "Choose the paired roaster below.")
    }

    func start() {
        guard !busy else { return }
        guard !live || target != nil else { return }
        trace.removeAll()
        busy = true
        tx = 0
        rx = 0
        sim = Simulator()
        client = false
        status = "Starting"
        do {
            #if TESTING
            let port = try Port(simulated: !live, root: testRoot)
            #else
            let port = try Port(simulated: !live)
            #endif
            self.port = port
            path = port.path
            waitingSince = ProcessInfo.processInfo.systemUptime
            status = "Waiting for Artisan"
            log("Port ready. Paste its path into Comm Port.")
            let pollTimer = Timer(timeInterval: Self.pollInterval, repeats: true) { [weak self] _ in
                MainActor.assumeIsolated { self?.poll() }
            }
            timer = pollTimer
            RunLoop.main.add(pollTimer, forMode: .common)
        } catch { stop(error.localizedDescription, failed: true) }
    }

    private func openRadio() throws {
        guard let choice = target else { throw BridgeError("Select the roaster again.") }
        let link = Radio(choice)
        radio = link
        link.failure = { [weak self, weak link] message in
            guard let self, let link, self.radio === link else { return }
            self.stop(message, failed: true)
        }
        link.incoming = { [weak self, weak link] data in
            guard let self, let link, self.radio === link else { return }
            self.deliver(data)
        }
        status = "Connecting"
        try link.open()
        guard radio === link else {
            _ = link.stop()
            throw BridgeError("Connection cancelled.")
        }
        status = "Bluetooth connected"
        log("RFCOMM channel \(choice.channel) opened.")
    }

    private func deliver(_ bytes: Data) {
        guard client, let port, !bytes.isEmpty else { return }
        do {
            try port.reply(bytes)
            rx += bytes.count
            record("→ client", bytes)
        } catch { stop(error.localizedDescription, failed: true) }
    }

    private func checkArmTimeout() {
        guard live else { return }
        let elapsed = ProcessInfo.processInfo.systemUptime - waitingSince
        if elapsed > TimeInterval(Self.armedSeconds) {
            stop("No client data after \(Self.armedSeconds) seconds.")
        }
    }

    private func poll() {
        guard let port else { return }
        do {
            let event = try port.poll()
            switch event {
            case .closed:
                let previous = radio
                radio = nil
                if let issue = previous?.stop() { throw BridgeError(issue) }
                waitingSince = ProcessInfo.processInfo.systemUptime
                client = false
                sim = Simulator()
                status = "Waiting for Artisan"
                log(live ? "Client closed. Port armed for \(Self.armedSeconds) s. Check heat at panel." :
                    "Client closed. Press ON in Artisan to resume.")
                return
            case .waiting:
                checkArmTimeout()
                return
            case .idle where live && !client:
                checkArmTimeout()
                return
            case .idle, .bytes:
                if !client {
                    client = true
                    status = "Client attached"
                    log("Serial client opened the port.")
                }
            }
            try radio?.tick()
            if case let .bytes(bytes) = event {
                record("← client", bytes)
                tx += bytes.count
                if live {
                    if radio == nil { try openRadio() }
                    // macOS may block during open. Never send after a detected hangup.
                    guard let radio, port.hasClient else {
                        throw BridgeError("Client left during connection. Data discarded.")
                    }
                    try radio.send(bytes)
                } else { deliver(try sim.receive(bytes)) }
            }
        } catch { stop(error.localizedDescription, failed: true) }
    }

    func stop(_ message: String, failed: Bool = false) {
        timer?.invalidate()
        timer = nil
        port = nil
        path = ""
        client = false
        let issue = radio?.stop()
        radio = nil
        busy = false
        status = failed || issue != nil ? "Check connection" : "Stopped"
        log(message)
        if let issue { log(issue) }
        if live { log("Check the physical controls. No automatic reconnect.") }
    }
}
