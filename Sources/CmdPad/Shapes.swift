import CoreGraphics

enum ShapeAction { case missionControl, undo, openNotes }

/// $1 Unistroke Recognizer (Wobbrock, Wilson and Li, 2007), trimmed to what CmdPad needs.
/// Draw a shape with one finger in the middle of the pad; the closest template wins if it scores well enough.
enum Shapes {
    struct Template {
        let name: String
        let action: ShapeAction
        let points: [CGPoint]
    }

    static let templates: [Template] = [
        Template(name: "Circle", action: .missionControl, points: normalize((0...32).map { CGPoint(x: cos(Double($0) / 32 * 2 * .pi), y: sin(Double($0) / 32 * 2 * .pi)) })),
        Template(name: "Z", action: .undo, points: normalize([CGPoint(x: 0, y: 1), CGPoint(x: 1, y: 1), CGPoint(x: 0, y: 0), CGPoint(x: 1, y: 0)])),
        Template(name: "Tick", action: .openNotes, points: normalize([CGPoint(x: 0, y: 0.5), CGPoint(x: 0.35, y: 0), CGPoint(x: 1, y: 1)])),
    ]

    static let minScore = 0.8
    private static let count = 64
    private static let size = 250.0

    static func recognize(_ stroke: [CGPoint]) -> (template: Template, score: Double)? {
        guard stroke.count >= 4 else { return nil }
        let pts = normalize(stroke)
        var best: (Template, Double)?
        for t in templates {
            let d = distanceAtBestAngle(pts, t.points)
            let score = 1 - d / (0.5 * (2.0).squareRoot() * size)
            if best == nil || score > best!.1 { best = (t, score) }
        }
        return best.map { ($0.0, $0.1) }
    }

    static func pathLength(_ p: [CGPoint]) -> Double {
        zip(p, p.dropFirst()).reduce(0) { $0 + hypot($1.1.x - $1.0.x, $1.1.y - $1.0.y) }
    }

    // MARK: $1 steps

    static func normalize(_ p: [CGPoint]) -> [CGPoint] {
        translateToOrigin(scaleToSquare(rotateToZero(resample(p))))
    }

    private static func resample(_ input: [CGPoint]) -> [CGPoint] {
        let interval = pathLength(input) / Double(count - 1)
        guard interval > 0 else { return Array(repeating: input[0], count: count) }
        var pts = input, out = [input[0]], acc = 0.0
        var i = 1
        while i < pts.count {
            let a = pts[i - 1], b = pts[i]
            let d = hypot(b.x - a.x, b.y - a.y)
            if acc + d >= interval {
                let t = (interval - acc) / d
                let q = CGPoint(x: a.x + t * (b.x - a.x), y: a.y + t * (b.y - a.y))
                out.append(q)
                pts.insert(q, at: i)
                acc = 0
            } else {
                acc += d
            }
            i += 1
        }
        if out.count == count - 1 { out.append(input.last!) }
        return Array(out.prefix(count))
    }

    private static func centroid(_ p: [CGPoint]) -> CGPoint {
        CGPoint(x: p.reduce(0) { $0 + $1.x } / Double(p.count), y: p.reduce(0) { $0 + $1.y } / Double(p.count))
    }

    private static func rotate(_ p: [CGPoint], by a: Double) -> [CGPoint] {
        let c = centroid(p)
        return p.map { CGPoint(x: ($0.x - c.x) * cos(a) - ($0.y - c.y) * sin(a) + c.x, y: ($0.x - c.x) * sin(a) + ($0.y - c.y) * cos(a) + c.y) }
    }

    private static func rotateToZero(_ p: [CGPoint]) -> [CGPoint] {
        let c = centroid(p)
        return rotate(p, by: -atan2(c.y - p[0].y, c.x - p[0].x))
    }

    private static func scaleToSquare(_ p: [CGPoint]) -> [CGPoint] {
        let xs = p.map(\.x), ys = p.map(\.y)
        let w = max(xs.max()! - xs.min()!, 1e-6), h = max(ys.max()! - ys.min()!, 1e-6)
        return p.map { CGPoint(x: $0.x * size / w, y: $0.y * size / h) }
    }

    private static func translateToOrigin(_ p: [CGPoint]) -> [CGPoint] {
        let c = centroid(p)
        return p.map { CGPoint(x: $0.x - c.x, y: $0.y - c.y) }
    }

    private static func pathDistance(_ a: [CGPoint], _ b: [CGPoint]) -> Double {
        zip(a, b).reduce(0) { $0 + hypot($1.0.x - $1.1.x, $1.0.y - $1.1.y) } / Double(a.count)
    }

    /// Golden section search over ±45° for the rotation that matches best.
    private static func distanceAtBestAngle(_ p: [CGPoint], _ t: [CGPoint]) -> Double {
        let phi = 0.5 * (-1 + 5.0.squareRoot())
        var a = -Double.pi / 4, b = Double.pi / 4
        var x1 = phi * a + (1 - phi) * b, f1 = pathDistance(rotate(p, by: x1), t)
        var x2 = (1 - phi) * a + phi * b, f2 = pathDistance(rotate(p, by: x2), t)
        while abs(b - a) > 0.035 {
            if f1 < f2 { b = x2; x2 = x1; f2 = f1; x1 = phi * a + (1 - phi) * b; f1 = pathDistance(rotate(p, by: x1), t) }
            else { a = x1; x1 = x2; f1 = f2; x2 = (1 - phi) * a + phi * b; f2 = pathDistance(rotate(p, by: x2), t) }
        }
        return min(f1, f2)
    }
}
