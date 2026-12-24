import XCTest
@testable import MacPad

final class LayoutTests: XCTestCase {
    let zones = Layout.zones(buttons: [.previous, .playPause, .next, .screenDraw])

    func testFourParts() {
        XCTAssertEqual(zones[Layout.zone(in: zones, at: CGPoint(x: 0.05, y: 0.5))].title, "Brightness")
        XCTAssertEqual(zones[Layout.zone(in: zones, at: CGPoint(x: 0.95, y: 0.5))].title, "Volume")
        XCTAssertEqual(zones[Layout.zone(in: zones, at: CGPoint(x: 0.2, y: 0.9))].title, "Previous")
        XCTAssertEqual(zones[Layout.zone(in: zones, at: CGPoint(x: 0.4, y: 0.9))].title, "Play / Pause")
        XCTAssertEqual(zones[Layout.zone(in: zones, at: CGPoint(x: 0.6, y: 0.9))].title, "Next")
        XCTAssertEqual(zones[Layout.zone(in: zones, at: CGPoint(x: 0.8, y: 1))].title, "Draw")
        XCTAssertEqual(zones[Layout.zone(in: zones, at: CGPoint(x: 0.5, y: 0.4))].kind, .pad)
    }

    func testButtonRowScales() {
        let one = Layout.zones(buttons: [.copy])
        XCTAssertEqual(one[Layout.zone(in: one, at: CGPoint(x: 0.5, y: 0.9))].title, "Copy")
        let eight = Layout.zones(buttons: Array(repeating: .copy, count: 8))
        XCTAssertEqual(eight.count, 2 + 4 + 1)   // 4 to a page
    }

    func testPages() {
        let six: [ActionSpec] = [.copy, .paste, .undo, .redo, .next, .previous]
        XCTAssertEqual(Layout.pages(six.count), 2)
        XCTAssertEqual(Layout.zones(buttons: six, page: 1).count, 2 + 2 + 1)
    }

    func testDefaultIsReset() {
        var layouts = [PadLayout()]
        layouts[0].buttons = [PadButton(.copy)]
        layouts.resetDefault()
        XCTAssertEqual(layouts[0].buttons.map(\.action), [.previous, .playPause, .next, .screenDraw])
    }

    func testSliderValue() {
        XCTAssertEqual(Layout.sliderValue(in: zones, at: CGPoint(x: 0.05, y: 0.39), zone: 0), 0.5, accuracy: 0.001)
        XCTAssertEqual(Layout.sliderValue(in: zones, at: CGPoint(x: 0.05, y: -1), zone: 0), 0)
        XCTAssertEqual(Layout.sliderValue(in: zones, at: CGPoint(x: 0.95, y: 0.78), zone: 1), 1)
    }
}
