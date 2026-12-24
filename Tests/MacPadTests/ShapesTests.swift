import XCTest
@testable import MacPad

final class ShapesTests: XCTestCase {
    private func jitter(_ p: [CGPoint], scale: Double, dx: Double, dy: Double) -> [CGPoint] {
        p.enumerated().map { i, q in CGPoint(x: q.x * scale + dx + 0.004 * Double(i % 3), y: q.y * scale + dy + 0.003 * Double(i % 2)) }
    }

    func testRecognizesTaughtShape() {
        let templates = Shapes.templates([Gesture.z])
        let z = jitter([CGPoint(x: 0, y: 1), CGPoint(x: 0.5, y: 1), CGPoint(x: 1, y: 1), CGPoint(x: 0.5, y: 0.5), CGPoint(x: 0, y: 0), CGPoint(x: 0.5, y: 0), CGPoint(x: 1, y: 0)], scale: 0.3, dx: 0.3, dy: 0.2)
        let r = Shapes.recognize(z, templates: templates)
        XCTAssertEqual(r?.template.name, "Z")
        XCTAssertGreaterThan(r?.score ?? 0, Shapes.minScore)
    }

    func testTooShortOrNoTemplatesIsNil() {
        XCTAssertNil(Shapes.recognize([CGPoint(x: 0.5, y: 0.5), CGPoint(x: 0.5, y: 0.5)], templates: Shapes.templates([Gesture.z])))
        XCTAssertNil(Shapes.recognize((0...10).map { CGPoint(x: Double($0) / 10, y: 0) }, templates: []))
    }
}
