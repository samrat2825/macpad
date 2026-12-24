import AppKit

enum Actions {
    static func perform(_ a: Action) {
        // NX_KEYTYPE_PLAY, NX_KEYTYPE_NEXT, NX_KEYTYPE_PREVIOUS
        let key: Int32 = switch a { case .playPause: 16; case .next: 17; case .previous: 18 }
        for down in [true, false] {
            let flag = down ? 0xa : 0xb
            NSEvent.otherEvent(with: .systemDefined, location: .zero, modifierFlags: NSEvent.ModifierFlags(rawValue: UInt(flag << 8)),
                               timestamp: 0, windowNumber: 0, context: nil, subtype: 8,
                               data1: Int(key << 16 | Int32(flag << 8)), data2: -1)?
                .cgEvent?.post(tap: .cghidEventTap)
        }
    }

    // shortcut: AppleScript costs ~20 ms a call, fine for a slider that updates every 2%; move to CoreAudio if it ever lags
    static func volume() -> Double {
        Double(NSAppleScript(source: "output volume of (get volume settings)")?.executeAndReturnError(nil).int32Value ?? 0) / 100
    }

    static func setVolume(_ v: Double) {
        NSAppleScript(source: "set volume output volume \(Int((v * 100).rounded()))")?.executeAndReturnError(nil)
    }
}
