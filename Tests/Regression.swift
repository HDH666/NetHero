import AppKit
import ServiceManagement
#if !COMMAND_LINE_TESTS
import XCTest
#endif

private func expect(_ condition: Bool, _ message: String = "Regression check failed",
                    file: StaticString = #file, line: UInt = #line) {
    #if !COMMAND_LINE_TESTS
    XCTAssertTrue(condition, message, file: file, line: line)
    #else
    precondition(condition, message, file: file, line: line)
    #endif
}

func checkSampling() {
    let epoch = ContinuousClock.now
    func instant(_ seconds: Double) -> ContinuousClock.Instant {
        epoch.advanced(by: .seconds(seconds))
    }

    let examples: [(UInt64, String)] = [
        (0,"0B"), (99,"99B"), (100,"100B"), (1024,"1.0K"), (2560,"2.5K"),
        (10 << 20,"10M"), (999 << 20,"999M"), (1 << 30,"1.0G"), (.max,"16E")
    ]
    for (bytes, expected) in examples {
        expect(TrafficFormatter.formatSpeed(bytes).label == expected, "Unexpected abbreviation for \(bytes)")
    }
    let start = TrafficSnapshot(links: [
        1: TrafficBytes(rx: 4_294_967_294, tx: 90),
        2: TrafficBytes(rx: 200, tx: 100)
    ], time: instant(1))
    let next = TrafficSnapshot(links: [
        1: TrafficBytes(rx: 4_294_967_300, tx: 12),
        3: TrafficBytes(rx: 5_000_000, tx: 5_000_000)
    ], time: instant(2))
    let delta = next.delta(from: start)
    expect(delta == DirectionalBytes(rx: 6, tx: nil))

    let monitor = NetworkTrafficMonitor()
    // Rollbacks affect only the missing direction. The other rate and totals survive.
    func pair(_ time: Double, _ rx: UInt64, _ tx: UInt64) -> TrafficSnapshot {
        TrafficSnapshot(links: [1: TrafficBytes(rx: rx, tx: tx)], time: instant(time))
    }
    monitor.record(pair(0, 100, 100))
    monitor.record(pair(2, 300, 5))
    expect(monitor.speed == DirectionalBytes(rx: 100, tx: nil))
    expect(TrafficFormatter.formatSpeed(monitor.speed.tx).label == "–")
    expect(monitor.total == TrafficBytes(rx: 200, tx: 0))
    monitor.record(pair(4, 1, 5))
    expect(monitor.speed == DirectionalBytes(rx: nil, tx: 0))
    expect(TrafficFormatter.formatSpeed(monitor.speed.tx).label == "0B")
    monitor.record(pair(6, 21, 45))
    expect(monitor.speed == DirectionalBytes(rx: 10, tx: 20))
    expect(monitor.total == TrafficBytes(rx: 220, tx: 40))
    let mixed = TrafficSnapshot(links: [
        1: TrafficBytes(rx: 0, tx: 110),
        2: TrafficBytes(rx: 220, tx: 0)
    ], time: instant(3))
    expect(mixed.delta(from: start) == DirectionalBytes(rx: 20, tx: 20))

    func snapshot(_ seconds: Double, _ rx: UInt64) -> TrafficSnapshot {
        TrafficSnapshot(links: [1: TrafficBytes(rx: rx, tx: rx / 2)], time: instant(seconds))
    }
    monitor.record(snapshot(0, 100), reset: true)
    expect(monitor.speed == DirectionalBytes() && monitor.total == TrafficBytes())
    monitor.record(snapshot(2, 2148))
    expect(monitor.speed == DirectionalBytes(rx: 1024, tx: 512))
    monitor.record(nil)
    expect(monitor.speed == DirectionalBytes() && monitor.total.rx == 2048)
    expect(TrafficFormatter.formatSpeed(monitor.speed.rx).label == "–")
    monitor.record(snapshot(6, 4196))
    expect(monitor.total.rx == 4096 && monitor.speed.rx == 512)
    monitor.record(nil)
    monitor.record(nil)
    monitor.record(snapshot(12, 6244))
    expect(monitor.total.rx == 6144 && monitor.speed == DirectionalBytes())
    monitor.record(snapshot(14, 6244))
    expect(monitor.speed == DirectionalBytes(rx: 0, tx: 0))
    monitor.record(snapshot(14.5, 0))
    expect(monitor.speed == DirectionalBytes() && monitor.total.rx == 6144)
    monitor.record(snapshot(15, 7000), reset: true)
    expect(monitor.total == TrafficBytes() && monitor.speed == DirectionalBytes())
    monitor.record(snapshot(17, 7100))
    expect(monitor.total.rx == 100 && monitor.speed.rx == 50)
    monitor.record(nil, reset: true)
    monitor.record(snapshot(19, 9000))
    expect(monitor.total == TrafficBytes() && monitor.speed == DirectionalBytes())
    monitor.record(snapshot(24, 9100))
    expect(monitor.total.rx == 100 && monitor.speed == DirectionalBytes())
    monitor.record(TrafficSnapshot(links: [:], time: instant(26)))
    expect(monitor.speed == DirectionalBytes())
    monitor.record(snapshot(28, 20_000))
    expect(monitor.total.rx == 100 && monitor.speed == DirectionalBytes())
    monitor.record(snapshot(30, 20_000))
    expect(monitor.speed == DirectionalBytes(rx: 0, tx: 0))
    // A different interface and a 30-minute sleep each need a fresh rate interval.
    monitor.record(TrafficSnapshot(links: [2: TrafficBytes(rx: 80)], time: instant(32)))
    expect(monitor.speed == DirectionalBytes() && monitor.total.rx == 100)
    monitor.record(TrafficSnapshot(links: [2: TrafficBytes(rx: 480)], time: instant(1832)))
    expect(monitor.speed == DirectionalBytes() && monitor.total.rx == 500)
    monitor.record(TrafficSnapshot(links: [2: TrafficBytes(rx: 500)], time: instant(1834)))
    expect(monitor.speed.rx == 10 && monitor.total.rx == 520)
    print("Baseline, failed reads, recovery, long gaps and resets passed.")

    func record(_ name: String, index: UInt16) -> Data {
        var header = if_msghdr2()
        header.ifm_msglen = UInt16(MemoryLayout<if_msghdr2>.size + MemoryLayout<sockaddr_dl>.size)
        header.ifm_type = UInt8(RTM_IFINFO2)
        header.ifm_index = index
        header.ifm_flags = IFF_UP | IFF_RUNNING
        header.ifm_data.ifi_ibytes = 5_000_000_000
        var addr = sockaddr_dl()
        addr.sdl_len = UInt8(MemoryLayout<sockaddr_dl>.size)
        addr.sdl_family = UInt8(AF_LINK)
        addr.sdl_nlen = UInt8(name.utf8.count)
        withUnsafeMutableBytes(of: &addr.sdl_data) { $0.copyBytes(from: name.utf8) }
        return withUnsafeBytes(of: header) { Data($0) } + withUnsafeBytes(of: addr) { Data($0) }
    }
    let records = record("en0", index: 1) + record("utun2", index: 2) + record("en0x", index: 3)
    let result = records.withUnsafeBytes { NetworkTrafficMonitor.parse($0) }
    expect(result?.count == 1 && result?[1]?.rx == 5_000_000_000)
    expect(records.dropLast().withUnsafeBytes { NetworkTrafficMonitor.parse($0) } == nil)
    let short = Data([4, 0, UInt8(RTM_VERSION), UInt8(RTM_IFINFO2)])
    var invalidName = record("en0", index: 1)
    let address = MemoryLayout<if_msghdr2>.size
    invalidName[address + MemoryLayout<sockaddr_dl>.offset(of: \.sdl_nlen)!] = 255
    var invalidLength = record("en0", index: 1)
    invalidLength[address] = 1
    var invalidHardware = record("en0", index: 1)
    invalidHardware[address + MemoryLayout<sockaddr_dl>.offset(of: \.sdl_alen)!] = 255
    for malformed in [short, records + short, invalidName, invalidLength, invalidHardware] {
        let parsed = malformed.withUnsafeBytes { NetworkTrafficMonitor.parse($0) }
        expect(parsed == nil)
        monitor.record(snapshot(0, 100), reset: true)
        monitor.record(parsed.map { TrafficSnapshot(links: $0, time: instant(2)) })
        expect(monitor.speed == DirectionalBytes())
        monitor.record(snapshot(4, 500))
        expect(monitor.total.rx == 400 && monitor.speed.rx == 100)
    }
    expect(TrafficFormatter.formatBytes(1 << 21) == "2.00 MB")
    print("Formatting, interface changes, 64-bit counters and VPN exclusion passed.")
}

func checkRendering() {
    func columns(_ value: RateText, down: RateText? = nil, scale: Int)
        -> (arrow: [UInt8], unit: [UInt8], upper: [UInt8], lower: [UInt8]) {
        let image = SpeedRenderer.icon(up: value, down: down ?? value)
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
        let digits = pixels((7 * scale)..<(22 * scale))
        let half = digits.count / 2
        return (pixels(0..<(6 * scale)), pixels((23 * scale)..<width),
                Array(digits.prefix(half)), Array(digits.suffix(half)))
    }
    for scale in [1, 2] {
        let up = TrafficFormatter.formatSpeed(1)
        let down = TrafficFormatter.formatSpeed(888)
        let mixed = columns(up, down: down, scale: scale)
        expect(mixed.upper.contains { $0 != 0 } && mixed.lower.contains { $0 != 0 })
        expect(mixed.upper == columns(up, scale: scale).upper)
        expect(mixed.lower == columns(down, scale: scale).lower)
        expect(mixed.upper != columns(down, scale: scale).upper)
        expect(mixed.lower != columns(up, scale: scale).lower)
        let arrow = columns(TrafficFormatter.formatSpeed(0), scale: scale).arrow
        expect(arrow.contains { $0 != 0 })
        for unit in ["B", "K", "M", "G"] {
            let suffix = columns(RateText(number: "0", unit: unit), scale: scale).unit
            expect(suffix.contains { $0 != 0 })
            for number in ["1", "11", "1.2", "999", "888"] {
                let actual = columns(RateText(number: number, unit: unit), scale: scale)
                expect(actual.arrow == arrow && actual.unit == suffix, "Unstable columns for \(number)\(unit)")
            }
        }
    }
    expect(columns(TrafficFormatter.formatSpeed(nil), scale: 2).unit.allSatisfy { $0 == 0 })
    print("Digits, arrows and unit columns passed at 1x and 2x.")
}

private final class FakeLoginService: LoginService {
    var status: SMAppService.Status = .notRegistered
    var needsApproval = false
    var settingsOpened = 0
    func register() throws { status = needsApproval ? .requiresApproval : .enabled }
    func unregister() throws { status = .notRegistered }
    func openSettings() { settingsOpened += 1 }
}

func checkMenu() {
    _ = NSApplication.shared
    let service = FakeLoginService()
    let monitor = NetworkTrafficMonitor()
    let controller = StatusBarController(monitor: monitor, service: service)
    let menu = controller.menu
    let start = ContinuousClock.now
    monitor.record(TrafficSnapshot(links: [1: TrafficBytes()], time: start), reset: true)
    monitor.record(TrafficSnapshot(links: [1: TrafficBytes(rx: 2048, tx: 512)],
                                   time: start.advanced(by: .seconds(2))))
    controller.menuWillOpen(menu)
    expect(menu.items.count == 6 && menu.items[2].isSeparatorItem)
    expect(menu.items[0].title == "本次上传  512 B" && !menu.items[0].isEnabled)
    expect(menu.items[1].title == "本次下载  2.0 KB" && !menu.items[1].isEnabled)
    expect(menu.items.last?.title == "退出")
    menu.performActionForItem(at: menu.indexOfItem(withTitle: "重置统计"))
    expect(menu.items[0].title == "本次上传  0 B" && menu.items[1].title == "本次下载  0 B")
    expect(monitor.speed == DirectionalBytes() && monitor.total == TrafficBytes())

    let login = menu.item(withTitle: "开机自启")!
    func toggle() { menu.performActionForItem(at: menu.index(of: login)) }
    expect(login.state == .off)
    toggle()
    expect(login.state == .on && service.status == .enabled)
    toggle()
    expect(login.state == .off && service.status == .notRegistered)
    service.needsApproval = true
    toggle()
    expect(login.state == .off && service.settingsOpened == 1)
    toggle()
    expect(login.state == .off && service.settingsOpened == 2)
    controller.menuDidClose(menu)
    service.status = .enabled
    controller.menuWillOpen(menu)
    expect(login.state == .on)
    controller.menuDidClose(menu)
    print("Menu totals, reset, login toggling and system approval passed.")
}

#if !COMMAND_LINE_TESTS
final class NetworkSpeedBarTests: XCTestCase {
    func testSampling() { checkSampling() }
    @MainActor func testRendering() async { checkRendering() }
    @MainActor func testMenu() async { checkMenu() }
}
#endif
