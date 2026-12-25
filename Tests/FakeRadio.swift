import Foundation

struct Roaster: Identifiable {
    let id = "test"
    let name = "Test"
    let channel = 7
    static func paired() -> [Roaster] { [Roaster()] }
}

final class Radio {
    static var opens = 0
    static var closes = 0
    static var sends = 0
    static var mode = ""
    var incoming: ((Data) -> Void)?
    var failure: ((String) -> Void)?
    private var simulator = Simulator()
    init(_ target: Roaster) {}
    func open() throws {
        Radio.opens += 1
        if Radio.mode == "fail" { throw BridgeError("Open failed") }
        if Radio.mode == "delay" { Thread.sleep(forTimeInterval: 0.3) }
    }
    func stop() -> String? { Radio.closes += 1; return nil }
    func tick() throws {}
    func send(_ bytes: Data) throws {
        Radio.sends += 1
        if Radio.mode == "loss" { failure?("Link lost"); return }
        incoming?(try simulator.receive(bytes))
    }
}
