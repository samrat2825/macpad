import XCTest
@testable import MacPad

final class HoldComboTests: XCTestCase {
    func testAllKeysMustBeDown() {
        let combo = HoldCombo(keys: [.rightCommand, .rightOption])
        XCTAssertFalse(combo.isHeld(CGEventFlags(rawValue: 0x10)))
        XCTAssertFalse(combo.isHeld(CGEventFlags(rawValue: 0x10 | 0x20)))   // left ⌥ is not right ⌥
        XCTAssertTrue(combo.isHeld(CGEventFlags(rawValue: 0x10 | 0x40)))
    }

    func testReadsTheOldSingleKey() throws {
        let old = try JSONDecoder().decode([HoldCombo].self, from: Data(#"["leftShift"]"#.utf8))
        XCTAssertEqual(old, [HoldCombo(keys: [.leftShift])])
        XCTAssertEqual(String(decoding: try JSONEncoder().encode(old), as: UTF8.self), #"["leftShift"]"#)
        let three = [HoldCombo(keys: [.function, .leftControl, .leftOption])]
        XCTAssertEqual(try JSONDecoder().decode([HoldCombo].self, from: JSONEncoder().encode(three)), three)
    }
}
