import AppKit
import Combine
import CoreText

final class StatusBarController: NSObject, NSMenuDelegate {
    private let item = NSStatusBar.system.statusItem(withLength: 34)
    private let monitor = NetworkMonitor()
    private let settings = AppSettings.shared
    private let menu = NSMenu()
    private var preferencesWindowController: PreferencesWindowController?
    private var timer: Timer?
    private var subscription: AnyCancellable?
    private var previous = ""
    private var tracking = false

    override init() {
        super.init()
        menu.delegate = self
        menu.autoenablesItems = false
        for _ in 0..<2 { menu.addItem(withTitle: "", action: nil, keyEquivalent: "").isEnabled = false }
        menu.addItem(.separator())
        addAction("重置统计", #selector(resetStatistics), "r")
        addAction("偏好设置…", #selector(showPreferences), ",")
        menu.addItem(.separator())
        addAction("退出", #selector(quit), "q")
        item.menu = menu
        item.button?.toolTip = "上排为上传，下排为下载。点击查看本次累计流量。"
        item.button?.imagePosition = .imageOnly
        subscription = settings.$refreshInterval.sink { [weak self] interval in
            self?.schedule(interval.timeInterval)
        }
        refresh()
    }

    deinit { timer?.invalidate() }

    private func addAction(_ title: String, _ action: Selector, _ key: String = "") {
        menu.addItem(withTitle: title, action: action, keyEquivalent: key).target = self
    }

    private func schedule(_ seconds: TimeInterval) {
        timer?.invalidate()
        let next = Timer(timeInterval: seconds, repeats: true) { [weak self] _ in self?.refresh() }
        next.fireDate = Date(timeIntervalSinceNow: seconds)
        next.tolerance = min(0.1, seconds * 0.1)
        RunLoop.main.add(next, forMode: .common)
        timer = next
    }

    private func refresh() {
        monitor.sample()
        render()
        if tracking { updateMenu() }
    }

    private func render() {
        let up = SpeedFormatter.tiny(monitor.speed.tx)
        let down = SpeedFormatter.tiny(monitor.speed.rx)
        let key = up + "/" + down
        guard key != previous else { return }
        previous = key
        item.button?.image = Self.icon(up: up, down: down)
        item.button?.setAccessibilityLabel("上传 \(up) 每秒，下载 \(down) 每秒")
    }

    // A single template image avoids AppKit snapshotting a tree of subviews.
    static func icon(up: String, down: String) -> NSImage {
        // Reserve 6.5 pt for the arrow, 16 for three digits and 7.5 for the unit.
        // Only the number's left edge may move as the rate changes.
        let font = NSFont.monospacedDigitSystemFont(ofSize: 8, weight: .regular)
        let image = NSImage(size: NSSize(width: 30, height: 18), flipped: false) { _ in
            guard let context = NSGraphicsContext.current?.cgContext else { return false }
            context.saveGState()
            defer { context.restoreGState() }
            context.textMatrix = .identity

            func draw(_ text: String, at x: CGFloat, baseline: CGFloat, trailing: Bool = false) {
                let label = NSAttributedString(string: text, attributes: [.font: font])
                let line = CTLineCreateWithAttributedString(label)
                let offset = trailing ? CTLineGetTypographicBounds(line, nil, nil, nil) : 0
                context.textPosition = CGPoint(x: x - offset, y: baseline)
                CTLineDraw(line, context)
            }

            for (text, y, arrow) in [(up, CGFloat(9), "↑"), (down, CGFloat(0), "↓")] {
                let baseline = y + (9 - font.capHeight) / 2
                draw(arrow, at: 0, baseline: baseline)
                draw(String(text.dropLast()), at: 22.5, baseline: baseline, trailing: true)
                draw(String(text.suffix(1)), at: 22.5, baseline: baseline)
            }
            return true
        }
        image.isTemplate = true
        return image
    }

    private func updateMenu() {
        let lines = [
            "本次上传  " + SpeedFormatter.formatBytes(monitor.total.tx),
            "本次下载  " + SpeedFormatter.formatBytes(monitor.total.rx)
        ]
        for (index, text) in lines.enumerated() where menu.item(at: index)?.title != text {
            menu.item(at: index)?.title = text
        }
    }

    func menuWillOpen(_ menu: NSMenu) { tracking = true; updateMenu() }
    func menuDidClose(_ menu: NSMenu) { tracking = false }

    @objc func showPreferences() {
        if preferencesWindowController == nil {
            preferencesWindowController = PreferencesWindowController(settings: settings)
        }
        preferencesWindowController?.showWindow(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    @objc private func resetStatistics() {
        monitor.resetStatistics()
        render()
        updateMenu()
    }

    @objc private func quit() { NSApp.terminate(nil) }
}
