import Darwin
import Foundation

struct TrafficBytes: Equatable {
    var rx: UInt64 = 0
    var tx: UInt64 = 0
}

struct TrafficSnapshot {
    let links: [UInt16: TrafficBytes]
    let time: ContinuousClock.Instant

    func delta(from old: TrafficSnapshot) -> TrafficBytes? {
        var delta = TrafficBytes()
        var comparable = false
        for (index, now) in links {
            guard let previous = old.links[index] else { continue }
            guard now.rx >= previous.rx || now.tx >= previous.tx else { continue }
            comparable = true
            if now.rx >= previous.rx { delta.rx += now.rx - previous.rx }
            if now.tx >= previous.tx { delta.tx += now.tx - previous.tx }
        }
        return comparable ? delta : nil
    }
}

final class NetworkTrafficMonitor {
    private var last: TrafficSnapshot?
    private var buffer = Data(count: 16_384)
    private(set) var total = TrafficBytes()
    private(set) var speed: TrafficBytes?

    func sample(reset: Bool = false) {
        let links = readLinks()
        // Include sleep in the gap check, even when the system was awake only briefly.
        let time = ContinuousClock.now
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
        guard let last, let delta = now.delta(from: last) else { return }
        let dt = last.time.duration(to: now.time) / .seconds(1)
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
            guard bytes[offset + 3] == RTM_IFINFO2 else { continue }
            // A corrupt record invalidates the snapshot, otherwise we lose the baseline.
            guard length >= header + name else { return nil }
            let msg = bytes.loadUnaligned(fromByteOffset: offset, as: if_msghdr2.self)
            let flags = IFF_UP | IFF_RUNNING
            let address = offset + header
            let start = address + name
            let count = Int(bytes[address + MemoryLayout<sockaddr_dl>.offset(of: \.sdl_nlen)!])
            let addressLength = Int(bytes[address])
            let hardware = Int(bytes[address + MemoryLayout<sockaddr_dl>.offset(of: \.sdl_alen)!])
            let selector = Int(bytes[address + MemoryLayout<sockaddr_dl>.offset(of: \.sdl_slen)!])
            guard bytes[address + 1] == AF_LINK, addressLength <= length - header,
                  count > 0, name + count + hardware + selector <= addressLength else { return nil }
            guard msg.ifm_flags & flags == flags, count >= 3,
                  bytes[start..<(start + count)].starts(with: "en".utf8),
                  bytes[(start + 2)..<(start + count)].allSatisfy({ (48...57).contains($0) }) else { continue }
            links[msg.ifm_index] = TrafficBytes(rx: msg.ifm_data.ifi_ibytes, tx: msg.ifm_data.ifi_obytes)
        }
        return links
    }
}
