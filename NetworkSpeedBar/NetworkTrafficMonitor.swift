import Darwin
import Foundation

struct TrafficBytes: Equatable {
    var rx: UInt64 = 0
    var tx: UInt64 = 0
}

struct TrafficSnapshot {
    let links: [UInt16: TrafficBytes]
    let time: TimeInterval

    func delta(from old: TrafficSnapshot) -> TrafficBytes {
        var delta = TrafficBytes()
        for (index, now) in links {
            guard let previous = old.links[index] else { continue }
            if now.rx >= previous.rx { delta.rx += now.rx - previous.rx }
            if now.tx >= previous.tx { delta.tx += now.tx - previous.tx }
        }
        return delta
    }
}

final class NetworkTrafficMonitor {
    private var last: TrafficSnapshot?
    private var buffer = Data(count: 16_384)
    private(set) var total = TrafficBytes()
    private(set) var speed: TrafficBytes?

    func sample(reset: Bool = false) {
        let links = readLinks()
        let time = ProcessInfo.processInfo.systemUptime
        record(links.map { TrafficSnapshot(links: $0, time: time) }, reset: reset)
    }

    // A failed read invalidates the displayed rate, not the last good counters.
    func record(_ now: TrafficSnapshot?, reset: Bool = false) {
        speed = nil
        if reset {
            total = TrafficBytes()
            last = nil
        }
        guard let now else { return }
        defer { last = now }
        guard let last else { return }
        let dt = now.time - last.time
        let delta = now.delta(from: last)
        total.rx += delta.rx
        total.tx += delta.tx
        guard dt > 0.001, dt < 5 else { return }
        speed = TrafficBytes(rx: UInt64(Double(delta.rx) / dt), tx: UInt64(Double(delta.tx) / dt))
    }

    // Read native 64-bit counters. Avoid counting tunneled bytes again on utun.
    private func readLinks() -> [UInt16: TrafficBytes]? {
        var mib: [Int32] = [CTL_NET, PF_ROUTE, 0, 0, NET_RT_IFLIST2, 0]
        while true {
            var size = buffer.count
            let result = buffer.withUnsafeMutableBytes { raw in
                sysctl(&mib, 6, raw.baseAddress, &size, nil, 0)
            }
            if result == 0 {
                return buffer.withUnsafeBytes { raw in
                    Self.parse(UnsafeRawBufferPointer(rebasing: raw.prefix(size)))
                }
            }
            guard errno == ENOMEM, buffer.count < 1_048_576 else { break }
            buffer.count *= 2
        }
        return nil
    }

    static func parse(_ bytes: UnsafeRawBufferPointer) -> [UInt16: TrafficBytes]? {
        var links = [UInt16: TrafficBytes]()
        var offset = 0
        let header = MemoryLayout<if_msghdr2>.size
        let name = MemoryLayout<sockaddr_dl>.offset(of: \.sdl_data)!
        while offset < bytes.count {
            guard bytes.count - offset >= 4 else { return nil }
            let length = Int(bytes.loadUnaligned(fromByteOffset: offset, as: UInt16.self))
            guard length >= 4, length <= bytes.count - offset else { return nil }
            defer { offset += length }
            guard bytes[offset + 3] == RTM_IFINFO2, length >= header + name + 3 else { continue }
            let msg = bytes.loadUnaligned(fromByteOffset: offset, as: if_msghdr2.self)
            let flags = IFF_UP | IFF_RUNNING
            let address = offset + header
            let start = address + name
            let count = Int(bytes[address + MemoryLayout<sockaddr_dl>.offset(of: \.sdl_nlen)!])
            guard msg.ifm_flags & flags == flags,
                  bytes[address + 1] == AF_LINK, count >= 3, count <= length - header - name,
                  bytes[start..<(start + count)].starts(with: "en".utf8),
                  bytes[(start + 2)..<(start + count)].allSatisfy({ (48...57).contains($0) }) else { continue }
            links[msg.ifm_index] = TrafficBytes(rx: msg.ifm_data.ifi_ibytes, tx: msg.ifm_data.ifi_obytes)
        }
        return links
    }
}
