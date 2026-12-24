import XCTest
@testable import CmdPad

final class LayoutTests: XCTestCase {
    func testQuadrants() {
        XCTAssertEqual(Layout.zones[Layout.zone(at: CGPoint(x: 0.1, y: 0.9))].title, "Volume")
        XCTAssertEqual(Layout.zones[Layout.zone(at: CGPoint(x: 0.9, y: 0.9))].title, "Play / Pause")
        XCTAssertEqual(Layout.zones[Layout.zone(at: CGPoint(x: 0.1, y: 0.1))].title, "Previous")
        XCTAssertEqual(Layout.zones[Layout.zone(at: CGPoint(x: 1, y: 0))].title, "Next")
    }

    func testSliderValue() {
        XCTAssertEqual(Layout.sliderValue(at: CGPoint(x: 0.25, y: 0.75), zone: 0), 0.5, accuracy: 0.001)
        XCTAssertEqual(Layout.sliderValue(at: CGPoint(x: -1, y: 0.75), zone: 0), 0)
        XCTAssertEqual(Layout.sliderValue(at: CGPoint(x: 0.5, y: 0.75), zone: 0), 1)
    }
}
