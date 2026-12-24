import AppKit

/// Holds ⌘ down: the trackpad becomes the pad. Lets go: the trackpad is a trackpad again.
final class Controller {
    /// Apple renamed the Accessibility pane in macOS 27.
    static var permissionPane: String {
        let v = ProcessInfo.processInfo.operatingSystemVersion
        if v.majorVersion < 27 { return "Accessibility" }
        return v.minorVersion >= 3 ? "System & App Protection Override" : "Device Control and Data Access"
    }

    private let state = PadState()
    private lazy var overlay = Overlay(state: state)
    private var cmdHeld = false
    private var fingersDown = false
    private var tap: CFMachPort?
    private var active: [Int32: Int] = [:]   // finger id -> zone it landed in
    private var stroke: [CGPoint] = []       // finger path in the middle pad
    private var showTimer: Timer?
    var onStatus: ((String) -> Void)?

    func start() {
        state.levels = [.brightness: Actions.level(.brightness), .volume: Actions.level(.volume)]
        Multitouch.onFrame = { [weak self] in self?.frame($0) }
        Multitouch.start()
        AXIsProcessTrustedWithOptions([kAXTrustedCheckOptionPrompt.takeUnretainedValue(): true] as CFDictionary)
        installTap()
    }

    private func installTap() {
        let types: [CGEventType] = [.flagsChanged, .mouseMoved, .leftMouseDown, .leftMouseUp, .leftMouseDragged,
                                    .rightMouseDown, .rightMouseUp, .rightMouseDragged, .scrollWheel]
        let mask = types.reduce(CGEventMask(0)) { $0 | (1 << $1.rawValue) }
        let me = Unmanaged.passUnretained(self).toOpaque()
        diag("AXIsProcessTrusted=\(AXIsProcessTrusted())")
        guard let tap = CGEvent.tapCreate(tap: .cghidEventTap, place: .headInsertEventTap, options: .defaultTap,
                                          eventsOfInterest: mask, callback: { _, type, event, ref in
            Unmanaged<Controller>.fromOpaque(ref!).takeUnretainedValue().handle(type, event)
        }, userInfo: me) else {
            // No Accessibility permission yet: try again until the user grants it in System Settings.
            diag("full default tap failed")
            onStatus?("Needs permission: add CmdPad under \(Controller.permissionPane) and turn it on")
            DispatchQueue.main.asyncAfter(deadline: .now() + 2) { [weak self] in self?.installTap() }
            return
        }
        self.tap = tap
        diag("event tap installed")
        onStatus?("Hold ⌘ and touch the trackpad")
        CFRunLoopAddSource(CFRunLoopGetMain(), CFMachPortCreateRunLoopSource(nil, tap, 0), .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
    }

    private func handle(_ type: CGEventType, _ event: CGEvent) -> Unmanaged<CGEvent>? {
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            if let tap { CGEvent.tapEnable(tap: tap, enable: true) }
            return Unmanaged.passUnretained(event)
        }
        if type == .flagsChanged {
            diag("flags cmd=\(event.flags.contains(.maskCommand))")
            setCmd(event.flags.contains(.maskCommand))
            return Unmanaged.passUnretained(event)
        }
        // shortcut: ⌘-click and ⌘-scroll on the trackpad are swallowed too while ⌘ is held; add a per-app allowlist if that bites
        return cmdHeld && fingersDown ? nil : Unmanaged.passUnretained(event)
    }

    private func setCmd(_ held: Bool) {
        guard held != cmdHeld else { return }
        cmdHeld = held
        showTimer?.invalidate()
        if held {
            // Delay so ⌘C, ⌘V and friends do not flash the pad.
            showTimer = Timer.scheduledTimer(withTimeInterval: 0.3, repeats: false) { [weak self] _ in self?.overlay.show() }
        } else {
            overlay.hide()
            active.removeAll()
            stroke.removeAll()
            state.stroke = []
            state.finger = nil
            state.activeZone = nil
        }
    }

    private func frame(_ touches: [Touch]) {
        let down = touches.filter { $0.state == 3 || $0.state == 4 }   // makeTouch, touching
        fingersDown = !down.isEmpty
        guard cmdHeld else { return }
        if fingersDown { showTimer?.invalidate(); overlay.show() }

        let ids = Set(down.map(\.id))
        for (id, zone) in active where !ids.contains(id) {
            active[id] = nil
            if case .button(let a) = Layout.zones[zone].kind { Actions.perform(a) }
            if Layout.zones[zone].kind == .pad { finishStroke() }
        }
        for t in down {
            let p = CGPoint(x: Double(t.x), y: Double(t.y))
            let zone = active[t.id] ?? Layout.zone(at: p)
            active[t.id] = zone
            state.finger = p
            state.activeZone = zone
            if Layout.zones[zone].kind == .pad { stroke.append(p); state.stroke = stroke }
            if case .slider(let s) = Layout.zones[zone].kind {
                let v = Layout.sliderValue(at: p, zone: zone)
                if abs(v - (state.levels[s] ?? -1)) >= 0.02 { state.levels[s] = v; Actions.setLevel(s, v) }
            }
        }
        if down.isEmpty { state.finger = nil; state.activeZone = nil }
    }
}

extension Controller {
    /// Finger lifted in the middle pad: recognize the shape and run its action. A tap without movement does nothing.
    fileprivate func finishStroke() {
        defer { stroke.removeAll(); state.stroke = [] }
        guard Shapes.pathLength(stroke) > 0.15, let r = Shapes.recognize(stroke) else { return }
        diag("shape \(r.template.name) \(r.score)")
        guard r.score >= Shapes.minScore else { flash("?"); return }
        flash(r.template.name)
        Actions.perform(r.template.action)
    }

    private func flash(_ text: String) {
        state.message = text
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { [weak self] in if self?.state.message == text { self?.state.message = nil } }
    }
}

/// Appends a line to ~/Library/Logs/CmdPad.log. Temporary diagnostics while permissions on macOS 27 are sorted out.
func diag(_ line: String) {
    let url = FileManager.default.homeDirectoryForCurrentUser.appending(path: "Library/Logs/CmdPad.log")
    let data = Data("\(Date()) \(line)\n".utf8)
    if let h = try? FileHandle(forWritingTo: url) { h.seekToEndOfFile(); h.write(data); try? h.close() } else { try? data.write(to: url) }
}
