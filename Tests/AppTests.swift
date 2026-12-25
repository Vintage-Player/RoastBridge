import Foundation
@main struct Check {
    @MainActor static func main() throws {
        let session = Bridge()
        session.live = true
        session.start()
        precondition(!session.busy)
        #if MOCK_RADIO
        session.refresh()
        session.selected = "test"
        Radio.mode = CommandLine.arguments.dropFirst().first ?? ""
        #else
        session.live = false
        #endif
        precondition(!session.tracing)
        session.tracing = true
        session.start()
        guard session.busy else { fatalError(session.events.first!) }
        #if MOCK_RADIO
        precondition(Radio.opens == 0)
        #endif
        print(session.path)
        fflush(stdout)
        defer { try? FileManager.default.removeItem(at: session.testRoot) }
        let deadline = Date().addingTimeInterval(25)
        let path = session.path
        var opened = false
        var cycles = 0
        while session.busy && Date() < deadline {
            RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.01))
            if ["Client attached", "Bluetooth connected"].contains(session.status) { opened = true }
            if opened && session.status == "Waiting for Artisan" {
                precondition(session.path == path && FileManager.default.fileExists(atPath: path))
                opened = false
                cycles += 1
                if cycles == 3 { session.stop("End of test") }
            }
        }
        #if MOCK_RADIO
        if !Radio.mode.isEmpty {
            precondition(!session.busy && session.status == "Check connection")
            precondition(Radio.opens == 1 && Radio.closes == 1)
            precondition(Radio.sends == (Radio.mode == "loss" ? 1 : 0))
            return
        }
        precondition(Radio.opens == 3 && Radio.closes == 3)
        #endif
        precondition(session.trace.contains { $0.contains("← client") && $0.contains("READ") })
        precondition(session.trace.contains { $0.contains("→ client") && $0.contains(#"\r\n"#) })
        if CommandLine.arguments.contains("--trace") {
            print(session.trace.joined(separator: "\n"))
        }
        precondition(cycles == 3 && !session.busy && session.tx > 0 && session.rx > 0 && session.path.isEmpty)
    }
}
