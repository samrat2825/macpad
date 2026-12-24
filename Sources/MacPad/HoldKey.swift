import CoreGraphics
import Foundation

/// The modifier you hold to turn the trackpad into the pad. Right ⌘ by default: nobody copies or pastes with it.
enum HoldKey: String, CaseIterable {
    case rightCommand, leftCommand, rightOption, leftOption, leftControl, rightControl, leftShift, rightShift

    var title: String {
        switch self {
        case .rightCommand: "Right ⌘"; case .leftCommand: "Left ⌘"
        case .rightOption: "Right ⌥"; case .leftOption: "Left ⌥"
        case .leftControl: "Left ⌃"; case .rightControl: "Right ⌃"
        case .leftShift: "Left ⇧"; case .rightShift: "Right ⇧"
        }
    }

    var symbol: String { String(title.last!) }

    /// Virtual key code reported by a flagsChanged event.
    var keyCode: Int64 {
        switch self {
        case .leftCommand: 55; case .rightCommand: 54
        case .leftOption: 58; case .rightOption: 61
        case .leftControl: 59; case .rightControl: 62
        case .leftShift: 56; case .rightShift: 60
        }
    }

    var flag: CGEventFlags {
        switch self {
        case .leftCommand, .rightCommand: .maskCommand
        case .leftOption, .rightOption: .maskAlternate
        case .leftControl, .rightControl: .maskControl
        case .leftShift, .rightShift: .maskShift
        }
    }

    /// Is this key down after the given flagsChanged event? nil when another key changed.
    func isHeld(keyCode: Int64, flags: CGEventFlags) -> Bool? {
        keyCode == self.keyCode ? flags.contains(flag) : nil
    }

    static var current: HoldKey {
        get { HoldKey(rawValue: UserDefaults.standard.string(forKey: "holdKey") ?? "") ?? .rightCommand }
        set { UserDefaults.standard.set(newValue.rawValue, forKey: "holdKey") }
    }
}
