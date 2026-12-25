import AppKit

/// Holds the chosen key down: the trackpad becomes the pad. Double-tap the key: the pad locks on until the next double-tap.
final class Controller {
    /// Apple renamed the Accessibility pane in macOS 27.
    static var permissionPane: String {
        let v = ProcessInfo.processInfo.operatingSystemVersion
        if v.majorVersion < 27 { return "Accessibility" }
        return v.minorVersion >= 3 ? "System & App Protection Override" : "Device Control and Data Access"
    }

    let state = PadState()
    private lazy var overlay = Overlay(state: state)
    private lazy var screenDraw = ScreenDraw()
    private(set) var drawing = false
    private(set) var locked = false
    var onDrawing: ((Bool) -> Void)?
    var onStatus: ((String) -> Void)?

    private var keyHeld = false
    private var lastKeyDown = Date.distantPast
    private var fingersDown = false
    private var tap: CFMachPort?
    private var active: [Int32: Int] = [:]   // finger id -> zone it landed in
    private var stroke: [CGPoint] = []       // finger path in the middle pad
    private var showTimer: Timer?
    private var zones: [Zone] = []
    private var lastApp: String?             // last app in front, MacPad itself aside
    private var zonesStale = false           // layout changed while a finger was down

    private var swipeFrom: Double?           // two fingers on the button row: where they started
    private var swiped = false               // one page per swipe
    private var mirrorTouched = false        // a finger is down on the mirror, lifting it closes it
    private var gameTimer: Timer?
    private var gameTouched = false          // a finger is already down, so it has had its jump
    private var gameLocked = false           // the game locked the pad, so closing it unlocks
    private var pointerFingers: Set<Int32> = []   // fingers clicking the pad itself, not using it as a trackpad pad

    private var padActive: Bool { keyHeld || locked }

    func start() {
        state.levels = [.brightness: Actions.level(.brightness), .volume: Actions.level(.volume)]
        Multitouch.onFrame = { [weak self] in self?.frame($0) }
        Multitouch.start()
        // A locked pad stays up, so it has to follow app switches and Settings edits itself.
        NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main) { [weak self] _ in
            self?.closeGame()   // it takes the space bar: never leave it running behind another app
            self?.refreshZones()
        }
        Store.shared.onChange = { [weak self] in
            guard let self else { return }
            refreshZones()
            if tap != nil { onStatus?("Hold \(Store.shared.config.holdKey.title) and touch the trackpad") }
        }
        state.press = { [weak self] a in self?.run(a) }
        state.closeMirror = { [weak self] in self?.closeMirror() }
        state.jump = { [weak self] in self?.state.game?.jump() }
        state.closeGame = { [weak self] in self?.closeGame() }
        state.slide = { [weak self] s, v in self?.setLevel(s, v) }
        state.turn = { [weak self] page in self?.state.page = page; self?.refreshZones() }
        AXIsProcessTrustedWithOptions([kAXTrustedCheckOptionPrompt.takeUnretainedValue(): true] as CFDictionary)
        installTap()
    }

    private func installTap() {
        let types: [CGEventType] = [.flagsChanged, .mouseMoved, .leftMouseDown, .leftMouseUp, .leftMouseDragged,
                                    .rightMouseDown, .rightMouseUp, .rightMouseDragged, .scrollWheel, .keyDown]
        let mask = types.reduce(CGEventMask(0)) { $0 | (1 << $1.rawValue) }
        let me = Unmanaged.passUnretained(self).toOpaque()
        diag("AXIsProcessTrusted=\(AXIsProcessTrusted())")
        guard let tap = CGEvent.tapCreate(tap: .cghidEventTap, place: .headInsertEventTap, options: .defaultTap,
                                          eventsOfInterest: mask, callback: { _, type, event, ref in
            Unmanaged<Controller>.fromOpaque(ref!).takeUnretainedValue().handle(type, event)
        }, userInfo: me) else {
            // No permission yet: try again until the user grants it in System Settings.
            diag("full default tap failed")
            onStatus?("Needs permission: add MacPad under \(Controller.permissionPane) and turn it on")
            DispatchQueue.main.asyncAfter(deadline: .now() + 2) { [weak self] in self?.installTap() }
            return
        }
        self.tap = tap
        diag("event tap installed")
        onStatus?("Hold \(Store.shared.config.holdKey.title) and touch the trackpad")
        CFRunLoopAddSource(CFRunLoopGetMain(), CFMachPortCreateRunLoopSource(nil, tap, 0), .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
    }

    private func handle(_ type: CGEventType, _ event: CGEvent) -> Unmanaged<CGEvent>? {
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            if let tap { CGEvent.tapEnable(tap: tap, enable: true) }
            return Unmanaged.passUnretained(event)
        }
        if type == .flagsChanged {
            setHeld(Store.shared.config.holdKey.isHeld(event.flags))
            return Unmanaged.passUnretained(event)
        }
        if drawing, let r = handleDrawing(type, event) { return r }
        if type == .keyDown, state.game != nil {
            switch event.getIntegerValueField(.keyboardEventKeycode) {
            case 49:   // space: taken here, so it neither types nor opens Spotlight
                if event.getIntegerValueField(.keyboardEventAutorepeat) == 0 { state.game?.jump() }
                return nil
            case 53: closeGame(); return nil   // esc
            default: break
            }
        }
        if type == .keyDown {
            // Global shortcuts: ⌃⌥D draw on screen, ⌃⌥L lock the pad.
            let mods: CGEventFlags = [.maskControl, .maskAlternate]
            if event.flags.intersection([.maskControl, .maskAlternate, .maskCommand, .maskShift]) == mods {
                switch event.getIntegerValueField(.keyboardEventKeycode) {
                case 2: setDrawing(!drawing); return nil
                case 37: setLocked(!locked); return nil
                default: break
                }
            }
            return Unmanaged.passUnretained(event)
        }
        // Only while the key is physically held: a locked pad lets clicks and scrolls through.
        // A page swipe must not scroll the app underneath either.
        return (keyHeld && fingersDown) || (swipeFrom != nil && type == .scrollWheel) ? nil : Unmanaged.passUnretained(event)
    }

    private func setHeld(_ held: Bool) {
        guard held != keyHeld else { return }
        keyHeld = held
        showTimer?.invalidate()
        if held {
            if Date().timeIntervalSince(lastKeyDown) < 0.4 { setLocked(!locked) }
            lastKeyDown = Date()
            if locked { return }
            refreshZones()
            // Delay so shortcuts using the key do not flash the pad.
            showTimer = Timer.scheduledTimer(withTimeInterval: 0.3, repeats: false) { [weak self] _ in self?.overlay.show() }
        } else if !locked {
            hidePad()
        }
    }

    func setLocked(_ on: Bool) {
        locked = on
        state.locked = on
        if on { refreshZones(); overlay.show() }
        else if !keyHeld { hidePad() }
    }

    /// Builds the pad for the app in front. While Settings is in front: the layout being edited, unsaved changes included.
    private func refreshZones() {
        if let app = NSWorkspace.shared.frontmostApplication, app != .current { lastApp = app.bundleIdentifier }
        // Fingers point at zones by index: swap the zones only once they are all lifted.
        zonesStale = !active.isEmpty
        if zonesStale { return }
        let store = Store.shared
        let preview = NSApp.isActive ? (store.draft ?? store.config.layouts).first { $0.id == store.editing } : nil
        let buttons = (preview ?? store.config.layout(for: lastApp)).buttons.map(\.action)
        state.pages = Layout.pages(buttons.count)
        state.page = min(max(state.page, 0), state.pages - 1)
        zones = Layout.zones(buttons: buttons, page: state.page)
        state.zones = zones
    }

    /// Runs what a button or shape stands for, wherever it came from.
    private func run(_ action: ActionSpec) {
        switch action {
        case .screenDraw: setDrawing(!drawing)
        case .mirror:
            dropTouches()
            mirrorTouched = false
            state.mirror = true
            state.camera.start()
        case .miniGames: openGame()
        case .screenshot:
            // Out of the way first, or the pad is in the picture.
            overlay.hide()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { Actions.perform(action) }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { [weak self] in if self?.padActive == true { self?.overlay.show() } }
        default: Actions.perform(action)
        }
    }

    private func openGame() {
        dropTouches()
        gameTouched = true   // the finger that pressed the button does not also jump
        state.game = Runner(best: UserDefaults.standard.integer(forKey: "runner.best"))
        // Stays up after the hold key is let go, so both hands are free to play.
        if !locked { gameLocked = true; setLocked(true) }
        var last = Date()
        let timer = Timer(timeInterval: 1.0 / 60, repeats: true) { [weak self] _ in
            let now = Date()
            self?.state.game?.step(min(now.timeIntervalSince(last), 0.05))
            last = now
            if let best = self?.state.game?.best, best > UserDefaults.standard.integer(forKey: "runner.best") { UserDefaults.standard.set(best, forKey: "runner.best") }
        }
        RunLoop.main.add(timer, forMode: .common)
        gameTimer = timer
    }

    private func closeGame() {
        guard state.game != nil else { return }
        gameTimer?.invalidate()
        state.game = nil
        if gameLocked { gameLocked = false; setLocked(false) }
    }

    private func closeMirror() {
        mirrorTouched = false
        state.mirror = false
        state.camera.stop()
    }

    private func hidePad() {
        closeMirror()
        closeGame()
        overlay.hide()
        dropTouches()
        swipeFrom = nil
        state.page = 0
    }

    /// Forgets the fingers on the pad without running anything.
    private func dropTouches() {
        active.removeAll()
        stroke.removeAll()
        state.stroke = []
        state.finger = nil
        state.activeZone = nil
    }

    /// Two fingers moving sideways over the button row turn the page. True while it has the touches.
    private func swipe(_ down: [Touch]) -> Bool {
        let row = down.filter { Double($0.y) >= 1 - Layout.top && (Layout.edge...(1 - Layout.edge)).contains(Double($0.x)) }
        let x = row.reduce(0) { $0 + Double($1.x) } / Double(max(row.count, 1))
        if swipeFrom == nil {
            guard row.count >= 2, state.pages > 1 else { return false }
            swipeFrom = x
            swiped = false
            dropTouches()
        } else if down.isEmpty {
            swipeFrom = nil
            if zonesStale { refreshZones() }
        } else if !swiped, row.count >= 2, abs(x - swipeFrom!) > 0.08 {
            swiped = true
            state.page += x < swipeFrom! ? 1 : -1   // fingers move left: next page
            refreshZones()
        }
        return true
    }

    private func frame(_ touches: [Touch]) {
        var down = touches.filter { $0.state == 3 || $0.state == 4 }   // makeTouch, touching
        fingersDown = !down.isEmpty
        guard padActive, !zones.isEmpty else { return }
        // Locked pad: a finger that lands while the pointer is on the pad is there to click it.
        pointerFingers.formIntersection(down.map(\.id))
        if down.count > 1 { pointerFingers.removeAll() }   // two fingers: a page swipe
        else if let t = down.first, locked, !keyHeld, active[t.id] == nil, overlay.contains(NSEvent.mouseLocation) { pointerFingers.insert(t.id) }
        down.removeAll { pointerFingers.contains($0.id) }
        if !down.isEmpty { showTimer?.invalidate(); overlay.show() }

        if state.game != nil {
            // Holding the key, touching the trackpad jumps too.
            if keyHeld && !down.isEmpty && !gameTouched { state.game?.jump() }
            gameTouched = !down.isEmpty
            return
        }
        if state.mirror {
            // The zones are hidden. Holding the key, a tap closes the mirror; a locked pad is closed by clicking it.
            if !down.isEmpty { mirrorTouched = keyHeld } else if mirrorTouched { closeMirror() }
            return
        }
        if swipe(down) { return }

        let ids = Set(down.map(\.id))
        for (id, zone) in active where !ids.contains(id) {
            active[id] = nil
            if case .button(let a) = zones[zone].kind { run(a) }
            if zones[zone].kind == .pad { finishStroke() }
        }
        if zonesStale && down.isEmpty { refreshZones() }
        for t in down {
            let p = CGPoint(x: Double(t.x), y: Double(t.y))
            let zone = active[t.id] ?? Layout.zone(in: zones, at: p)
            active[t.id] = zone
            state.finger = p
            state.activeZone = zone
            if zones[zone].kind == .pad { stroke.append(p); state.stroke = stroke }
            if case .slider(let s) = zones[zone].kind {
                let v = Layout.sliderValue(in: zones, at: p, zone: zone)
                setLevel(s, v)
            }
        }
        if down.isEmpty { state.finger = nil; state.activeZone = nil }
    }

    private func setLevel(_ s: Dial, _ v: Double) {
        if abs(v - (state.levels[s] ?? -1)) >= 0.02 { state.levels[s] = v; Actions.setLevel(s, v) }
    }

    func setDrawing(_ on: Bool) {
        guard on != drawing else { return }
        drawing = on
        on ? screenDraw.show() : screenDraw.hide()
        onDrawing?(on)
    }

    /// Screen drawing: the trackpad press draws, so the app underneath never sees the click. nil lets the event through.
    private func handleDrawing(_ type: CGEventType, _ event: CGEvent) -> Unmanaged<CGEvent>?? {
        switch type {
        case .leftMouseDown: screenDraw.begin(event.location); return .some(nil)
        case .leftMouseDragged: screenDraw.move(event.location); return .some(nil)
        case .leftMouseUp: screenDraw.end(); return .some(nil)
        case .keyDown:
            switch event.getIntegerValueField(.keyboardEventKeycode) {
            case 53: setDrawing(false); return .some(nil)          // esc
            case 51, 117: screenDraw.clear(); return .some(nil)    // delete, forward delete
            default: return nil
            }
        default: return nil
        }
    }

    /// Finger lifted in the middle pad: teach, or recognize the shape and run its action. A tap without movement does nothing.
    private func finishStroke() {
        defer { stroke.removeAll(); state.stroke = [] }
        guard Shapes.pathLength(stroke) > 0.15 else { return }
        if let samples = state.recording {
            guard samples.count < 3 else { return }
            // A stroke that the earlier ones would not recognise teaches nothing: ask for it again.
            let earlier = Shapes.templates([Gesture(name: "", action: .undo, samples: samples)])
            if !samples.isEmpty, (Shapes.recognize(stroke, templates: earlier)?.score ?? 0) < Shapes.minScore {
                state.message = "Different shape, draw it again \(samples.count + 1)/3"
                return
            }
            state.recording = samples + [stroke]
            state.message = samples.count == 2 ? "Now name it in Settings" : "Draw it \(samples.count + 2)/3"
            return
        }
        guard let r = Shapes.recognize(stroke, templates: Shapes.templates(Store.shared.config.gestures)) else { return }
        diag("shape \(r.template.name) \(r.score)")
        guard r.score >= Shapes.minScore else { flash("?"); return }
        flash(r.template.name)
        run(r.template.action)
    }

    private func flash(_ text: String) {
        state.message = text
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { [weak self] in if self?.state.message == text { self?.state.message = nil } }
    }
}

/// Appends a line to ~/Library/Logs/MacPad.log.
func diag(_ line: String) {
    let url = FileManager.default.homeDirectoryForCurrentUser.appending(path: "Library/Logs/MacPad.log")
    let data = Data("\(Date()) \(line)\n".utf8)
    if let h = try? FileHandle(forWritingTo: url) { h.seekToEndOfFile(); h.write(data); try? h.close() } else { try? data.write(to: url) }
}
