import AppKit

enum Actions {
    static func perform(_ a: Action) {
        // NX_KEYTYPE_PLAY, NX_KEYTYPE_NEXT, NX_KEYTYPE_PREVIOUS
        guard a != .screenDraw else { return }   // handled by Controller
        let key: Int32 = switch a { case .playPause: 16; case .next: 17; case .previous: 18; case .screenDraw: 0 }
        for down in [true, false] {
            let flag = down ? 0xa : 0xb
            NSEvent.otherEvent(with: .systemDefined, location: .zero, modifierFlags: NSEvent.ModifierFlags(rawValue: UInt(flag << 8)),
                               timestamp: 0, windowNumber: 0, context: nil, subtype: 8,
                               data1: Int(key << 16 | Int32(flag << 8)), data2: -1)?
                .cgEvent?.post(tap: .cghidEventTap)
        }
    }

    static func perform(_ a: ShapeAction) {
        switch a {
        case .missionControl:
            NSWorkspace.shared.open(URL(fileURLWithPath: "/System/Applications/Mission Control.app"))
        case .openNotes:
            if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple.Notes") { NSWorkspace.shared.openApplication(at: url, configuration: .init()) }
        case .undo:
            for down in [true, false] {   // ⌘Z, key code 6
                let e = CGEvent(keyboardEventSource: nil, virtualKey: 6, keyDown: down)
                e?.flags = .maskCommand
                e?.post(tap: .cghidEventTap)
            }
        }
    }

    static func level(_ s: Slider) -> Double {
        switch s {
        case .volume:
            // shortcut: AppleScript costs ~20 ms a call, fine for a slider that updates every 2%; move to CoreAudio if it ever lags
            return Double(NSAppleScript(source: "output volume of (get volume settings)")?.executeAndReturnError(nil).int32Value ?? 0) / 100
        case .brightness:
            var b: Float = 0
            if let f = displayServices("DisplayServicesGetBrightness") {
                _ = unsafeBitCast(f, to: (@convention(c) (CGDirectDisplayID, UnsafeMutablePointer<Float>) -> Int32).self)(CGMainDisplayID(), &b)
            }
            return Double(b)
        }
    }

    static func setLevel(_ s: Slider, _ v: Double) {
        switch s {
        case .volume:
            NSAppleScript(source: "set volume output volume \(Int((v * 100).rounded()))")?.executeAndReturnError(nil)
        case .brightness:
            if let f = displayServices("DisplayServicesSetBrightness") {
                _ = unsafeBitCast(f, to: (@convention(c) (CGDirectDisplayID, Float) -> Int32).self)(CGMainDisplayID(), Float(v))
            }
        }
    }

    // Private framework; it is how Control Center sets brightness. External displays without DDC are ignored.
    private static let ds = dlopen("/System/Library/PrivateFrameworks/DisplayServices.framework/DisplayServices", RTLD_NOW)
    private static func displayServices(_ name: String) -> UnsafeMutableRawPointer? { ds.flatMap { dlsym($0, name) } }
}
