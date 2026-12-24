import XCTest
@testable import MacPad

final class LayoutTests: XCTestCase {
    func testFourParts() {
        XCTAssertEqual(Layout.zones[Layout.zone(at: CGPoint(x: 0.05, y: 0.5))].title, "Brightness")
        XCTAssertEqual(Layout.zones[Layout.zone(at: CGPoint(x: 0.95, y: 0.5))].title, "Volume")
        XCTAssertEqual(Layout.zones[Layout.zone(at: CGPoint(x: 0.2, y: 0.9))].title, "Previous")
        XCTAssertEqual(Layout.zones[Layout.zone(at: CGPoint(x: 0.4, y: 0.9))].title, "Play / Pause")
        XCTAssertEqual(Layout.zones[Layout.zone(at: CGPoint(x: 0.6, y: 0.9))].title, "Next")
        XCTAssertEqual(Layout.zones[Layout.zone(at: CGPoint(x: 0.8, y: 1))].title, "Draw")
        XCTAssertEqual(Layout.zones[Layout.zone(at: CGPoint(x: 0.5, y: 0.4))].kind, .pad)
    }

    func testSliderValue() {
        // vertical slider on the left edge, bottom to top
        XCTAssertEqual(Layout.sliderValue(at: CGPoint(x: 0.05, y: 0.39), zone: 0), 0.5, accuracy: 0.001)
        XCTAssertEqual(Layout.sliderValue(at: CGPoint(x: 0.05, y: -1), zone: 0), 0)
        XCTAssertEqual(Layout.sliderValue(at: CGPoint(x: 0.95, y: 0.78), zone: 1), 1)
    }
}
