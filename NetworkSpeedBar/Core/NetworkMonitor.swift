import Darwin
import Foundation

final class NetworkMonitor {
    private var last: SpeedSnapshot?
    private var buffer = Data(count: 16_384)
    private(set) var total = LinkBytes()
    private(set) var speed = LinkBytes()

    func sample() {
        guard let links = readLinks() else { return }
        let now = SpeedSnapshot(links: links, time: ProcessInfo.processInfo.systemUptime)
        defer { last = now }
        speed = LinkBytes()
        guard let last else { return }
        let dt = now.time - last.time
        let delta = now.delta(from: last)
        total.rx += delta.rx
        total.tx += delta.tx
        guard dt > 0.001, dt < 5 else { return }
        speed.rx = UInt64(Double(delta.rx) / dt)
        speed.tx = UInt64(Double(delta.tx) / dt)
    }

    func resetStatistics() {
        last = nil
        total = LinkBytes()
        speed = LinkBytes()
        sample()
    }

    // Read native 64-bit counters. Avoid counting tunneled bytes again on utun.
    private func readLinks() -> [UInt16: LinkBytes]? {
        var mib: [Int32] = [CTL_NET, PF_ROUTE, 0, 0, NET_RT_IFLIST2, 0]
        for _ in 0..<2 {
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

    static func parse(_ bytes: UnsafeRawBufferPointer) -> [UInt16: LinkBytes]? {
        var links = [UInt16: LinkBytes]()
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
            let start = offset + header + name
            guard msg.ifm_flags & flags == flags, bytes[start] == 101, bytes[start+1] == 110,
                  (48...57).contains(bytes[start+2]) else { continue } // en0, en1, ...
            links[msg.ifm_index] = LinkBytes(rx: msg.ifm_data.ifi_ibytes, tx: msg.ifm_data.ifi_obytes)
        }
        return links
    }
}
