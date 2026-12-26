import AppKit

let examples: [(UInt64, String)] = [
    (0,"0B"), (99,"99B"), (100,"100B"), (1024,"1.0K"), (2560,"2.5K"),
    (10 << 20,"10M"), (999 << 20,"999M"), (1 << 30,"1.0G"), (.max,"16E")
]
for (bytes, expected) in examples {
    precondition(TrafficFormatter.formatSpeed(bytes).label == expected, "Unexpected abbreviation for \(bytes)")
}
let start = TrafficSnapshot(links: [
    1: TrafficBytes(rx: 4_294_967_294, tx: 90),
    2: TrafficBytes(rx: 200, tx: 100)
], time: 1)
let next = TrafficSnapshot(links: [
    1: TrafficBytes(rx: 4_294_967_300, tx: 12),
    3: TrafficBytes(rx: 5_000_000, tx: 5_000_000)
], time: 2)
let delta = next.delta(from: start)
precondition(delta.rx == 6 && delta.tx == 0)

let monitor = NetworkTrafficMonitor()
func snapshot(_ seconds: Double, _ rx: UInt64) -> TrafficSnapshot {
    TrafficSnapshot(links: [1: TrafficBytes(rx: rx, tx: rx / 2)], time: seconds)
}
monitor.record(snapshot(0, 100))
precondition(monitor.speed == nil && monitor.total == TrafficBytes())
monitor.record(snapshot(2, 2148))
precondition(monitor.speed == TrafficBytes(rx: 1024, tx: 512))
monitor.record(nil)
precondition(monitor.speed == nil && monitor.total.rx == 2048)
precondition(TrafficFormatter.formatSpeed(monitor.speed?.rx).label == "–")
monitor.record(snapshot(6, 4196))
precondition(monitor.total.rx == 4096 && monitor.speed?.rx == 512)
monitor.record(nil)
monitor.record(nil)
monitor.record(snapshot(12, 6244))
precondition(monitor.total.rx == 6144 && monitor.speed == nil)
monitor.record(snapshot(14, 6244))
precondition(monitor.speed == TrafficBytes())
monitor.record(snapshot(15, 7000), reset: true)
precondition(monitor.total == TrafficBytes() && monitor.speed == nil)
monitor.record(snapshot(17, 7100))
precondition(monitor.total.rx == 100 && monitor.speed?.rx == 50)
monitor.record(nil, reset: true)
monitor.record(snapshot(19, 9000))
precondition(monitor.total == TrafficBytes() && monitor.speed == nil)
monitor.record(snapshot(24, 9100))
precondition(monitor.total.rx == 100 && monitor.speed == nil)
monitor.record(TrafficSnapshot(links: [:], time: 26))
monitor.record(snapshot(28, 20_000))
precondition(monitor.total.rx == 100 && monitor.speed == TrafficBytes())
print("Baseline, failed reads, recovery, long gaps and resets passed.")

func record(_ name: String, index: UInt16) -> Data {
    var header = if_msghdr2()
    header.ifm_msglen = UInt16(MemoryLayout<if_msghdr2>.size + MemoryLayout<sockaddr_dl>.size)
    header.ifm_type = UInt8(RTM_IFINFO2)
    header.ifm_index = index
    header.ifm_flags = IFF_UP | IFF_RUNNING
    header.ifm_data.ifi_ibytes = 5_000_000_000
    var addr = sockaddr_dl()
    addr.sdl_family = UInt8(AF_LINK)
    addr.sdl_nlen = UInt8(name.utf8.count)
    withUnsafeMutableBytes(of: &addr.sdl_data) { $0.copyBytes(from: name.utf8) }
    return withUnsafeBytes(of: header) { Data($0) } + withUnsafeBytes(of: addr) { Data($0) }
}
let records = record("en0", index: 1) + record("utun2", index: 2) + record("en0x", index: 3)
let result = records.withUnsafeBytes { NetworkTrafficMonitor.parse($0) }
precondition(result?.count == 1 && result?[1]?.rx == 5_000_000_000)
precondition(records.dropLast().withUnsafeBytes { NetworkTrafficMonitor.parse($0) } == nil)
precondition(TrafficFormatter.formatBytes(1 << 21) == "2.00 MB")
print("Formatting, interface changes, 64-bit counters and VPN exclusion passed.")

// Compare rendered columns, including the two rows at Retina scale.
func columns(_ value: RateText, scale: Int) -> ([UInt8], [UInt8]) {
    let image = SpeedRenderer.icon(up: value, down: value)
    let width = 30 * scale
    let height = 18 * scale
    let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: width, pixelsHigh: height,
                                  bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                  colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    bitmap.size = image.size
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
    image.draw(in: NSRect(origin: .zero, size: image.size))
    NSGraphicsContext.restoreGraphicsState()
    func pixels(_ xs: Range<Int>) -> [UInt8] {
        (0..<height).flatMap { y in
            xs.map { x in bitmap.bitmapData![y * bitmap.bytesPerRow + 4 * x + 3] }
        }
    }
    return (pixels(0..<(6 * scale)), pixels((23 * scale)..<width))
}
for scale in [1, 2] {
    let arrow = columns(TrafficFormatter.formatSpeed(0), scale: scale).0
    precondition(arrow.contains { $0 != 0 })
    for unit in ["B", "K", "M", "G"] {
        let suffix = columns(RateText(number: "0", unit: unit), scale: scale).1
        precondition(suffix.contains { $0 != 0 })
        for number in ["1", "11", "1.2", "999", "888"] {
            let actual = columns(RateText(number: number, unit: unit), scale: scale)
            precondition(actual.0 == arrow && actual.1 == suffix, "Unstable columns for \(number)\(unit)")
        }
    }
}
print("Arrow and unit columns are stable at 1x and 2x.")

precondition(columns(TrafficFormatter.formatSpeed(nil), scale: 2).1.allSatisfy { $0 == 0 })
