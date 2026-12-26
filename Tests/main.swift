import Foundation

let examples: [(UInt64, String)] = [
    (0,"0B"), (99,"99B"), (100,"100B"), (1024,"1.0K"), (2560,"2.5K"),
    (10 << 20,"10M"), (999 << 20,"999M"), (1 << 30,"1.0G"), (.max,"16E")
]
for (bytes, expected) in examples {
    precondition(SpeedFormatter.tiny(bytes) == expected, "Unexpected abbreviation for \(bytes)")
}
let start = SpeedSnapshot(links: [
    1: LinkBytes(rx: 4_294_967_294, tx: 90),
    2: LinkBytes(rx: 200, tx: 100)
], time: 1)
let next = SpeedSnapshot(links: [
    1: LinkBytes(rx: 4_294_967_300, tx: 12),
    3: LinkBytes(rx: 5_000_000, tx: 5_000_000)
], time: 2)
let delta = next.delta(from: start)
precondition(delta.rx == 6 && delta.tx == 0)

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
let records = record("en0", index: 1) + record("utun2", index: 2)
let result = records.withUnsafeBytes { NetworkMonitor.parse($0) }
precondition(result?.count == 1 && result?[1]?.rx == 5_000_000_000)
precondition(records.dropLast().withUnsafeBytes { NetworkMonitor.parse($0) } == nil)
precondition(SpeedFormatter.formatBytes(1 << 21) == "2.00 MB")
print("Formatting, interface changes, 64-bit counters and VPN exclusion passed.")

// Compare rendered columns, including the two rows at Retina scale.
import AppKit
func columns(_ value: String, scale: Int) -> ([UInt8], [UInt8]) {
    let image = StatusBarController.icon(up: value, down: value)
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
    let arrow = columns("0B", scale: scale).0
    precondition(arrow.contains { $0 != 0 })
    for unit in ["B", "K", "M", "G"] {
        let suffix = columns("0" + unit, scale: scale).1
        precondition(suffix.contains { $0 != 0 })
        for number in ["1", "11", "1.2", "999", "888"] {
            let actual = columns(number + unit, scale: scale)
            precondition(actual.0 == arrow && actual.1 == suffix, "Unstable columns for \(number)\(unit)")
        }
    }
}
print("Arrow and unit columns are stable at 1x and 2x.")
