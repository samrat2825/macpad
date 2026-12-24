import CoreGraphics

enum Dial { case brightness, volume }

enum Kind: Equatable { case button(ActionSpec), slider(Dial), pad }

/// A region of the trackpad. `rect` is in normalized trackpad coordinates: x 0...1 left to right, y 0...1 bottom to top.
struct Zone {
    let title: String
    let symbol: String
    let kind: Kind
    let rect: CGRect

    var isVertical: Bool { rect.height > rect.width }
}

enum Layout {
    static let edge = 0.15   // width of the side sliders
    static let top = 0.22    // height of the button row
    static let perPage = 4   // buttons on screen at once; the rest are a two-finger swipe away

    static func pages(_ count: Int) -> Int { max(1, (count + perPage - 1) / perPage) }

    /// Same four parts as ZincWolf Trackpad: sliders on the edges, the layout's buttons along the top, a draw pad in the middle.
    static func zones(buttons all: [ActionSpec], page: Int = 0) -> [Zone] {
        let buttons = Array(all.dropFirst(page * perPage).prefix(perPage))
        // Later pages keep the slot width of a full page.
        let n = all.count > perPage ? perPage : max(all.count, 1)
        let w = (1 - 2 * edge) / Double(n)
        return [
            Zone(title: "Brightness", symbol: "sun.max.fill", kind: .slider(.brightness), rect: CGRect(x: 0, y: 0, width: edge, height: 1 - top)),
            Zone(title: "Volume", symbol: "speaker.wave.2.fill", kind: .slider(.volume), rect: CGRect(x: 1 - edge, y: 0, width: edge, height: 1 - top)),
        ] + buttons.enumerated().map { i, a in
            Zone(title: a.title, symbol: a.symbol, kind: .button(a), rect: CGRect(x: edge + Double(i) * w, y: 1 - top, width: w, height: top))
        } + [
            Zone(title: "", symbol: "", kind: .pad, rect: CGRect(x: edge, y: 0, width: 1 - 2 * edge, height: 1 - top)),
        ]
    }

    static func zone(in zones: [Zone], at p: CGPoint) -> Int {
        // CGRect.contains excludes the far edge, so a finger at x == 1 would fall through
        let q = CGPoint(x: min(max(p.x, 0), 0.999), y: min(max(p.y, 0), 0.999))
        return zones.firstIndex { $0.rect.contains(q) } ?? zones.count - 1
    }

    /// Position of the finger along the slider, 0...1. Vertical sliders run bottom to top.
    static func sliderValue(in zones: [Zone], at p: CGPoint, zone: Int) -> Double {
        let z = zones[zone], r = z.rect
        let v = z.isVertical ? (p.y - r.minY) / r.height : (p.x - r.minX) / r.width
        return min(1, max(0, v))
    }
}
