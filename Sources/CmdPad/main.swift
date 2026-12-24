import AppKit
import ServiceManagement

final class AppDelegate: NSObject, NSApplicationDelegate {
    private let controller = Controller()
    private var item: NSStatusItem!

    func applicationDidFinishLaunching(_ note: Notification) {
        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.button?.image = NSImage(systemSymbolName: "rectangle.and.hand.point.up.left.filled", accessibilityDescription: "CmdPad")
        if item.button?.image == nil { item.button?.title = "⌘▭" }
        let menu = NSMenu()
        menu.addItem(withTitle: "Hold ⌘ and touch the trackpad", action: nil, keyEquivalent: "")
        menu.addItem(.separator())
        let login = menu.addItem(withTitle: "Launch at Login", action: #selector(toggleLogin(_:)), keyEquivalent: "")
        login.state = SMAppService.mainApp.status == .enabled ? .on : .off
        menu.addItem(withTitle: "Quit CmdPad", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        item.menu = menu
        controller.start()
    }

    @objc private func toggleLogin(_ sender: NSMenuItem) {
        do {
            if SMAppService.mainApp.status == .enabled { try SMAppService.mainApp.unregister() } else { try SMAppService.mainApp.register() }
            sender.state = SMAppService.mainApp.status == .enabled ? .on : .off
        } catch { NSLog("CmdPad: launch at login failed: \(error)") }
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
