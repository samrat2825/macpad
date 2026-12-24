import XCTest
@testable import MacPad

final class ShapesTests: XCTestCase {
    private func jitter(_ p: [CGPoint], scale: Double, dx: Double, dy: Double) -> [CGPoint] {
        p.enumerated().map { i, q in CGPoint(x: q.x * scale + dx + 0.004 * Double(i % 3), y: q.y * scale + dy + 0.003 * Double(i % 2)) }
    }

    func testRecognizesBuiltInShapes() {
        let circle = (0...40).map { CGPoint(x: 0.5 + 0.2 * cos(Double($0) / 40 * 2 * .pi), y: 0.5 + 0.2 * sin(Double($0) / 40 * 2 * .pi)) }
        let z = jitter([CGPoint(x: 0, y: 1), CGPoint(x: 0.5, y: 1), CGPoint(x: 1, y: 1), CGPoint(x: 0.5, y: 0.5), CGPoint(x: 0, y: 0), CGPoint(x: 0.5, y: 0), CGPoint(x: 1, y: 0)], scale: 0.3, dx: 0.3, dy: 0.2)
        let tick = jitter([CGPoint(x: 0, y: 0.5), CGPoint(x: 0.2, y: 0.25), CGPoint(x: 0.35, y: 0), CGPoint(x: 0.7, y: 0.5), CGPoint(x: 1, y: 1)], scale: 0.25, dx: 0.4, dy: 0.3)
        for (name, stroke) in [("Circle", circle), ("Z", z), ("Tick", tick)] {
            let r = Shapes.recognize(stroke)
            XCTAssertEqual(r?.template.name, name)
            XCTAssertGreaterThan(r?.score ?? 0, Shapes.minScore)
        }
    }

    func testTooShortIsNil() {
        XCTAssertNil(Shapes.recognize([CGPoint(x: 0.5, y: 0.5), CGPoint(x: 0.5, y: 0.5)]))
    }
}
