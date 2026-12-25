import Foundation

@main struct PortTests {
    static func main() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        var sim = Simulator()
        let part = try sim.receive(Data("CHAN;2100\r\nREA".utf8))
        precondition(part == Data("#OK\r\n".utf8))
        let response = try sim.receive(Data("D\n".utf8))
        precondition(response.starts(with: Data("24.0,".utf8)))
        var port: Port? = try Port(simulated: true, root: root)
        precondition((try? Port(simulated: false, root: root)) == nil)
        let path = port!.path
        print(path)
        fflush(stdout)
        let until = Date().addingTimeInterval(10)
        while Date() < until {
            switch try port!.poll() {
            case .closed:
                port = nil
                precondition(!FileManager.default.fileExists(atPath: path))
                print("Closed")
                return
            case .bytes(let data): try port!.reply(sim.receive(data))
            default: usleep(10000)
            }
        }
        fatalError("Client timeout")
    }
}
