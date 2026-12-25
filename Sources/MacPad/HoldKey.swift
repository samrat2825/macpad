import CoreGraphics
import Foundation

/// A modifier that can be part of the hold combination.
enum HoldKey: String, Codable, CaseIterable {
    case rightCommand, leftCommand, rightOption, leftOption, leftControl, rightControl, leftShift, rightShift, function

    var title: String {
        switch self {
        case .rightCommand: "Right ⌘"; case .leftCommand: "Left ⌘"
        case .rightOption: "Right ⌥"; case .leftOption: "Left ⌥"
        case .leftControl: "Left ⌃"; case .rightControl: "Right ⌃"
        case .leftShift: "Left ⇧"; case .rightShift: "Right ⇧"
        case .function: "fn"
        }
    }

    /// The bit in an event's flags that says this key, on this side of the keyboard, is down.
    var bit: UInt64 {
        switch self {
        case .leftControl: 0x1; case .leftShift: 0x2; case .rightShift: 0x4; case .leftCommand: 0x8
        case .rightCommand: 0x10; case .leftOption: 0x20; case .rightOption: 0x40; case .rightControl: 0x2000
        case .function: CGEventFlags.maskSecondaryFn.rawValue
        }
    }

    static func down(in flags: CGEventFlags) -> [HoldKey] { allCases.filter { flags.rawValue & $0.bit != 0 } }
}

/// The one to three keys held together to turn the trackpad into the pad. Right ⌘ by default: nobody copies or pastes with it.
struct HoldCombo: Codable, Equatable {
    static let standard = HoldCombo(keys: [.rightCommand])
    static let limit = 3
    var keys: [HoldKey]

    var title: String { keys.map(\.title).joined(separator: " + ") }

    func isHeld(_ flags: CGEventFlags) -> Bool { keys.allSatisfy { flags.rawValue & $0.bit != 0 } }

    init(keys: [HoldKey]) { self.keys = keys }

    // One key is written as a plain name, which is what versions up to 0.8 saved and can still read.
    init(from decoder: Decoder) throws {
        let value = try decoder.singleValueContainer()
        let saved = try (try? [value.decode(HoldKey.self)]) ?? value.decode([HoldKey].self)
        keys = saved.isEmpty ? HoldCombo.standard.keys : saved
    }

    func encode(to encoder: Encoder) throws {
        var value = encoder.singleValueContainer()
        if keys.count == 1 { try value.encode(keys[0]) } else { try value.encode(keys) }
    }
}
