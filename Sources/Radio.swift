import Foundation
import IOBluetooth

struct Roaster: Identifiable {
    let id: String
    let name: String
    let device: IOBluetoothDevice
    let channel: UInt8

    private static let serialPortProfile: UInt16 = 0x1101
    private static let rfcommChannels: ClosedRange<UInt8> = 1...30

    static func paired() -> [Roaster] {
        let devices = IOBluetoothDevice.pairedDevices() as? [IOBluetoothDevice] ?? []
        return devices.compactMap { device in
            guard let address = device.addressString, !address.isEmpty else { return nil }
            let records = device.services as? [IOBluetoothSDPServiceRecord] ?? []
            let ids = Set(records.compactMap { record -> UInt8? in
                var id: UInt8 = 0
                guard record.matchesUUID16(serialPortProfile), record.getRFCOMMChannelID(&id) == 0,
                      rfcommChannels.contains(id) else { return nil }
                return id
            })
            guard ids.count == 1, let id = ids.first else { return nil }
            return Roaster(id: address, name: device.name ?? "Serial device", device: device, channel: id)
        }.sorted { $0.id < $1.id }
    }
}

final class Radio: NSObject, IOBluetoothRFCOMMChannelDelegate {
    private static let maxPendingBytes = 4096
    private static let writeTimeout: TimeInterval = 1
    private let target: Roaster
    private var channel: IOBluetoothRFCOMMChannel?
    private var ownsConnection = false
    private var inFlight: NSData?
    private var started = 0.0
    private var pending = Data()
    var incoming: ((Data) -> Void)?
    var failure: ((String) -> Void)?
    init(_ target: Roaster) { self.target = target }

    private func check(_ code: IOReturn, _ label: String) throws {
        if code != 0 { throw BridgeError(String(format: "%@: 0x%08X", label, code)) }
    }

    func open() throws {
        guard !target.device.isConnected() else { throw BridgeError("Device already connected. Close other clients.") }
        try check(target.device.openConnection(), "Bluetooth")
        ownsConnection = true
        guard target.device.isConnected() else { throw BridgeError("Bluetooth link not confirmed.") }
        let status = target.device.openRFCOMMChannelSync(&channel, withChannelID: target.channel, delegate: self)
        try check(status, "RFCOMM")
        guard channel?.isOpen() == true else { throw BridgeError("RFCOMM channel unavailable.") }
    }

    func stop() -> String? {
        failure = nil
        incoming = nil
        var issue: String?
        if let ch = channel {
            _ = ch.setDelegate(nil)
            if ch.isOpen() && ch.close() != 0 { issue = "Channel close failed." }
        }
        channel = nil
        if ownsConnection && target.device.isConnected() && target.device.closeConnection() != 0 {
            issue = "Bluetooth close failed."
        }
        ownsConnection = false
        pending.removeAll()
        inFlight = nil
        return issue
    }

    func send(_ bytes: Data) throws {
        guard bytes.count + pending.count <= Self.maxPendingBytes else { throw BridgeError("Serial queue full.") }
        pending.append(bytes)
        try tick()
    }

    func tick() throws {
        guard let ch = channel, ch.isOpen() else { throw BridgeError("Bluetooth disconnected.") }
        let now = ProcessInfo.processInfo.systemUptime
        if inFlight != nil {
            if now - started > Self.writeTimeout { throw BridgeError("Bluetooth write timed out.") }
            return
        }
        guard !pending.isEmpty else { return }
        let count = min(Int(ch.getMTU()), pending.count)
        guard count > 0 else { throw BridgeError("Invalid channel size.") }
        let block = NSData(data: Data(pending.prefix(count)))
        pending.removeFirst(count)
        inFlight = block
        started = now
        try check(ch.writeAsync(UnsafeMutableRawPointer(mutating: block.bytes),
                                length: UInt16(count), refcon: nil), "Bluetooth write")
    }

    func rfcommChannelWriteComplete(_ ch: IOBluetoothRFCOMMChannel!, refcon: UnsafeMutableRawPointer!, status: IOReturn) {
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            if status != 0 { self.failure?("Bluetooth write failed.") }
            else { self.inFlight = nil }
        }
    }

    func rfcommChannelClosed(_ ch: IOBluetoothRFCOMMChannel!) {
        DispatchQueue.main.async { [weak self] in self?.failure?("Remote channel closed.") }
    }

    func rfcommChannelData(_ ch: IOBluetoothRFCOMMChannel!, data: UnsafeMutableRawPointer!, length: Int) {
        guard let data, length > 0 else { return }
        let copy = Data(bytes: data, count: length)
        DispatchQueue.main.async { [weak self] in self?.incoming?(copy) }
    }
}
