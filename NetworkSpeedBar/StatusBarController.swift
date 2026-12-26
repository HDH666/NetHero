import AppKit
import ServiceManagement

final class StatusBarController: NSObject, NSMenuDelegate {
    private let item = NSStatusBar.system.statusItem(withLength: 34)
    private let monitor = NetworkTrafficMonitor()
    private let uploaded = NSMenuItem()
    private let downloaded = NSMenuItem()
    private let loginItem = NSMenuItem(title: "开机自启", action: #selector(toggleLogin), keyEquivalent: "")
    private var timer: Timer?
    private var previous: (up: RateText, down: RateText)?
    private var tracking = false

    override init() {
        super.init()
        let menu = NSMenu()
        menu.delegate = self
        menu.autoenablesItems = false
        for row in [uploaded, downloaded] {
            row.isEnabled = false
            menu.addItem(row)
        }
        menu.addItem(.separator())
        menu.addItem(withTitle: "重置统计", action: #selector(resetStatistics), keyEquivalent: "r").target = self
        loginItem.target = self
        menu.addItem(loginItem)
        menu.addItem(withTitle: "退出", action: #selector(quit), keyEquivalent: "q").target = self
        item.menu = menu
        item.button?.toolTip = "上排为上传，下排为下载。点击查看本次累计流量。"
        item.button?.imagePosition = .imageOnly
        refresh()
        let interval: TimeInterval = 2
        let timer = Timer(timeInterval: interval, repeats: true) { [weak self] _ in self?.refresh() }
        timer.fireDate = Date(timeIntervalSinceNow: interval)
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    deinit { timer?.invalidate() }

    private func refresh() {
        monitor.sample()
        render()
        if tracking { updateMenu() }
    }

    private func render() {
        let up = TrafficFormatter.formatSpeed(monitor.speed?.tx)
        let down = TrafficFormatter.formatSpeed(monitor.speed?.rx)
        guard previous?.up != up || previous?.down != down else { return }
        previous = (up, down)
        item.button?.image = SpeedRenderer.icon(up: up, down: down)
        item.button?.setAccessibilityLabel(monitor.speed == nil ? "网速暂不可用" : "上传 \(up.label) 每秒，下载 \(down.label) 每秒")
    }

    private func updateMenu() {
        let tx = "本次上传  " + TrafficFormatter.formatBytes(monitor.total.tx)
        let rx = "本次下载  " + TrafficFormatter.formatBytes(monitor.total.rx)
        if uploaded.title != tx { uploaded.title = tx }
        if downloaded.title != rx { downloaded.title = rx }
    }

    func menuWillOpen(_ menu: NSMenu) {
        tracking = true
        updateMenu()
        updateLoginItem()
    }

    private func updateLoginItem() {
        loginItem.state = SMAppService.mainApp.status == .enabled ? .on : .off
    }

    @objc private func toggleLogin() {
        let service = SMAppService.mainApp
        defer { updateLoginItem() }
        do {
            switch service.status {
            case .enabled:
                try service.unregister()
            case .requiresApproval:
                SMAppService.openSystemSettingsLoginItems()
            case .notRegistered, .notFound:
                try service.register()
                if service.status == .requiresApproval {
                    SMAppService.openSystemSettingsLoginItems()
                }
            @unknown default:
                SMAppService.openSystemSettingsLoginItems()
            }
        } catch {
            let alert = NSAlert(error: error)
            alert.messageText = "无法更改开机自启设置"
            alert.informativeText = error.localizedDescription
            alert.runModal()
        }
    }

    func menuDidClose(_ menu: NSMenu) { tracking = false }

    @objc private func resetStatistics() {
        monitor.sample(reset: true)
        render()
        updateMenu()
    }

    @objc private func quit() { NSApp.terminate(nil) }
}
