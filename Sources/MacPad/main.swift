import AppKit
import ServiceManagement

final class AppDelegate: NSObject, NSApplicationDelegate {
    private let controller = Controller()
    private var item: NSStatusItem!

    func applicationDidFinishLaunching(_ note: Notification) {
        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.button?.image = NSImage(systemSymbolName: "rectangle.and.hand.point.up.left.filled", accessibilityDescription: "MacPad")
        if item.button?.image == nil { item.button?.title = "⌘▭" }
        let menu = NSMenu()
        let status = menu.addItem(withTitle: "Starting…", action: nil, keyEquivalent: "")
        controller.onStatus = { status.title = $0 }
        menu.addItem(withTitle: "Open System Settings…", action: #selector(openSettings), keyEquivalent: "")
        let keyMenu = NSMenu()
        for k in HoldKey.allCases {
            let item = keyMenu.addItem(withTitle: k.title, action: #selector(pickKey(_:)), keyEquivalent: "")
            item.representedObject = k.rawValue
            item.state = k == HoldKey.current ? .on : .off
        }
        let keyItem = menu.addItem(withTitle: "Hold Key", action: nil, keyEquivalent: "")
        keyItem.submenu = keyMenu
        menu.addItem(.separator())
        let draw = menu.addItem(withTitle: "Draw on Screen", action: #selector(toggleDraw), keyEquivalent: "d")
        controller.onDrawing = { draw.state = $0 ? .on : .off }
        menu.addItem(.separator())
        let login = menu.addItem(withTitle: "Launch at Login", action: #selector(toggleLogin(_:)), keyEquivalent: "")
        login.state = SMAppService.mainApp.status == .enabled ? .on : .off
        menu.addItem(withTitle: "Quit MacPad", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        item.menu = menu
        controller.start()
    }

    @objc private func pickKey(_ sender: NSMenuItem) {
        HoldKey.current = HoldKey(rawValue: sender.representedObject as? String ?? "") ?? .rightCommand
        sender.menu?.items.forEach { $0.state = $0 == sender ? .on : .off }
    }

    @objc private func toggleDraw() { controller.setDrawing(!controller.drawing) }

    @objc private func openSettings() {
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!)
    }

    @objc private func toggleLogin(_ sender: NSMenuItem) {
        do {
            if SMAppService.mainApp.status == .enabled { try SMAppService.mainApp.unregister() } else { try SMAppService.mainApp.register() }
            sender.state = SMAppService.mainApp.status == .enabled ? .on : .off
        } catch { NSLog("MacPad: launch at login failed: \(error)") }
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
