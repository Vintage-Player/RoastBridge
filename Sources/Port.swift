import Foundation
import Darwin

struct BridgeError: LocalizedError {
    let message: String
    init(_ message: String) { self.message = message }
    var errorDescription: String? { message }
}

final class Port {
    private static let readBufferSize = 4096
    enum Event { case waiting, idle, bytes(Data), closed }
    private var master: Int32 = -1
    private var lock: Int32 = -1
    private var published = false
    private var attached = false
    let path: String

    init(simulated: Bool, root: URL = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Application Support/RoastBridge")) throws {
        let fm = FileManager.default
        path = root.appendingPathComponent(simulated ? "Simulator" : "Roaster").path
        try fm.createDirectory(at: root, withIntermediateDirectories: true,
                               attributes: [.posixPermissions: 0o700])
        var info = stat()
        guard lstat(root.path, &info) == 0, info.st_uid == getuid(),
              info.st_mode & S_IFMT == S_IFDIR, info.st_mode & 0o077 == 0 else {
            throw BridgeError("Port folder must be private to your account.")
        }
        lock = Darwin.open(root.appendingPathComponent("session.lock").path,
                           O_CREAT | O_RDWR | O_NOFOLLOW | O_CLOEXEC, 0o600)
        guard lock >= 0, flock(lock, LOCK_EX | LOCK_NB) == 0 else {
            throw BridgeError("Another bridge is running or the port folder is unavailable.")
        }
        if let old = try? fm.destinationOfSymbolicLink(atPath: path), old.hasPrefix("/dev/ttys") {
            try fm.removeItem(atPath: path)
        }
        var slave: Int32 = -1
        var buffer = [CChar](repeating: 0, count: Int(PATH_MAX))
        guard openpty(&master, &slave, &buffer, nil, nil) == 0 else { throw BridgeError("Cannot create port.") }
        defer { Darwin.close(slave) }
        var settings = termios()
        guard tcgetattr(slave, &settings) == 0 else { throw BridgeError("Cannot read terminal settings.") }
        cfmakeraw(&settings)
        guard tcsetattr(slave, TCSANOW, &settings) == 0, fchmod(slave, 0o600) == 0,
              fcntl(master, F_SETFL, O_NONBLOCK) == 0 else { throw BridgeError("Cannot configure port.") }
        try fm.createSymbolicLink(atPath: path, withDestinationPath: String(cString: buffer))
        published = true
    }

    deinit {
        if published { unlink(path) }
        if master >= 0 { Darwin.close(master) }
        if lock >= 0 { Darwin.close(lock) }
    }

    var hasClient: Bool {
        var descriptor = pollfd(fd: master, events: Int16(POLLOUT), revents: 0)
        return Darwin.poll(&descriptor, 1, 0) >= 0 &&
            descriptor.revents & Int16(POLLHUP | POLLERR | POLLNVAL) == 0
    }

    func poll() throws -> Event {
        var bytes = [UInt8](repeating: 0, count: Self.readBufferSize)
        let n = Darwin.read(master, &bytes, bytes.count)
        if n == 0 || (n < 0 && errno == EIO) {
            // Emit one close event, then wait for a new client on the same PTY.
            guard attached else { return .waiting }
            attached = false
            return .closed
        }
        if n < 0 {
            if errno == EINTR { return attached ? .idle : .waiting }
            guard errno == EAGAIN else { throw BridgeError("Port read failed.") }
            attached = true
            return .idle
        }
        attached = true
        return .bytes(Data(bytes.prefix(n)))
    }

    func reply(_ data: Data) throws {
        guard !data.isEmpty else { return }
        let count = data.withUnsafeBytes { Darwin.write(master, $0.baseAddress, $0.count) }
        guard count == data.count else { throw BridgeError("Client stopped accepting data.") }
    }
}

struct Simulator {
    private static let maxCommandBytes = 512
    private var buffer = Data()
    private var sample = 0
    mutating func receive(_ data: Data) throws -> Data {
        var answer = Data()
        for byte in data {
            guard byte == 10 else {
                if buffer.count >= Self.maxCommandBytes { throw BridgeError("Simulator command too long.") }
                if byte != 13 { buffer.append(byte) }
                continue
            }
            let command = String(decoding: buffer, as: UTF8.self)
            buffer.removeAll(keepingCapacity: true)
            if command == "READ" {
                sample += 1
                let t = Double(sample) / 5
                answer.append(Data(String(format: "24.0,%.1f,%.1f,0,0,0,0,0\r\n",
                    locale: Locale(identifier: "en_US_POSIX"), 23 + sin(t), 22 + sin(t * 0.8)).utf8))
            } else if ["CHAN;", "FILT;", "UNITS;"].contains(where: { command.hasPrefix($0) }) {
                answer.append(Data("#OK\r\n".utf8))
            }
        }
        return answer
    }
}
