import CoreGraphics

enum Action { case previous, playPause, next, screenDraw }

enum Slider { case brightness, volume }

enum Kind: Equatable { case button(Action), slider(Slider), pad }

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

    /// Same four parts as ZincWolf Trackpad: sliders on the edges, buttons along the top, a pad in the middle.
    /// The fourth button toggles drawing on the screen.
    static let zones: [Zone] = {
        let w = (1 - 2 * edge) / 4
        return [
            Zone(title: "Brightness", symbol: "sun.max.fill", kind: .slider(.brightness), rect: CGRect(x: 0, y: 0, width: edge, height: 1 - top)),
            Zone(title: "Volume", symbol: "speaker.wave.2.fill", kind: .slider(.volume), rect: CGRect(x: 1 - edge, y: 0, width: edge, height: 1 - top)),
            Zone(title: "Previous", symbol: "backward.fill", kind: .button(.previous), rect: CGRect(x: edge, y: 1 - top, width: w, height: top)),
            Zone(title: "Play / Pause", symbol: "playpause.fill", kind: .button(.playPause), rect: CGRect(x: edge + w, y: 1 - top, width: w, height: top)),
            Zone(title: "Next", symbol: "forward.fill", kind: .button(.next), rect: CGRect(x: edge + 2 * w, y: 1 - top, width: w, height: top)),
            Zone(title: "Draw", symbol: "pencil.tip.crop.circle", kind: .button(.screenDraw), rect: CGRect(x: edge + 3 * w, y: 1 - top, width: w, height: top)),
            // shortcut: the middle does nothing yet; this is where ZincWolf's drawn shapes go
            Zone(title: "", symbol: "", kind: .pad, rect: CGRect(x: edge, y: 0, width: 1 - 2 * edge, height: 1 - top)),
        ]
    }()

    static func zone(at p: CGPoint) -> Int {
        // CGRect.contains excludes the far edge, so a finger at x == 1 would fall through
        let q = CGPoint(x: min(max(p.x, 0), 0.999), y: min(max(p.y, 0), 0.999))
        return zones.firstIndex { $0.rect.contains(q) } ?? zones.count - 1
    }

    /// Position of the finger along the slider, 0...1. Vertical sliders run bottom to top.
    static func sliderValue(at p: CGPoint, zone: Int) -> Double {
        let z = zones[zone], r = z.rect
        let v = z.isVertical ? (p.y - r.minY) / r.height : (p.x - r.minX) / r.width
        return min(1, max(0, v))
    }
}
