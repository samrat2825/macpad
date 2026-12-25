import AppKit
import ServiceManagement
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate {
    private let controller = Controller()
    private var item: NSStatusItem!
    private var settings: NSWindow?

    func applicationDidFinishLaunching(_ note: Notification) {
        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.button?.image = NSImage(systemSymbolName: "rectangle.and.hand.point.up.left.filled", accessibilityDescription: "MacPad")
        if item.button?.image == nil { item.button?.title = "▭" }
        let menu = NSMenu()
        let status = menu.addItem(withTitle: "Starting…", action: nil, keyEquivalent: "")
        controller.onStatus = { status.title = $0 }
        menu.addItem(withTitle: "Open System Settings…", action: #selector(openSystemSettings), keyEquivalent: "")
        menu.addItem(.separator())
        // The shortcuts shown here are handled globally by the Controller's event tap, not by this menu.
        let draw = menu.addItem(withTitle: "Draw on Screen", action: #selector(toggleDraw), keyEquivalent: "d")
        draw.keyEquivalentModifierMask = [.control, .option]
        controller.onDrawing = { draw.state = $0 ? .on : .off }
        menu.addItem(withTitle: "Presenter Notes", action: #selector(toggleNotes), keyEquivalent: "")
        menu.addItem(withTitle: "Mini Games", action: #selector(toggleGames), keyEquivalent: "")
        let lock = menu.addItem(withTitle: "Lock Pad On", action: #selector(toggleLock), keyEquivalent: "l")
        lock.keyEquivalentModifierMask = [.control, .option]
        menu.addItem(withTitle: "Settings…", action: #selector(openSettings), keyEquivalent: "")
        menu.addItem(.separator())
        let login = menu.addItem(withTitle: "Launch at Login", action: #selector(toggleLogin(_:)), keyEquivalent: "")
        login.state = SMAppService.mainApp.status == .enabled ? .on : .off
        menu.addItem(withTitle: "Quit MacPad", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        item.menu = menu
        controller.start()
    }

    @objc private func toggleDraw() { controller.setDrawing(!controller.drawing) }
    @objc private func toggleNotes() { Actions.perform(.presenterNotes) }
    @objc private func toggleGames() { Actions.perform(.miniGames) }
    @objc private func toggleLock() { controller.setLocked(!controller.locked) }

    @objc private func openSettings() {
        if settings == nil {
            let w = NSWindow(contentRect: .zero, styleMask: [.titled, .closable], backing: .buffered, defer: false)
            w.title = "MacPad Settings"
            w.contentView = NSHostingView(rootView: SettingsView(controller: controller))
            w.isReleasedWhenClosed = false
            w.center()
            settings = w
        }
        settings?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    @objc private func openSystemSettings() {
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
