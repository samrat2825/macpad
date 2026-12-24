import CoreGraphics

enum Action { case previous, playPause, next }

enum Kind: Equatable { case button(Action), slider }

/// A region of the trackpad. `rect` is in normalized trackpad coordinates: x 0...1 left to right, y 0...1 bottom to top.
struct Zone {
    let title: String
    let symbol: String
    let kind: Kind
    let rect: CGRect
}

enum Layout {
    /// 2 x 2 grid. Top row: volume slider, play/pause. Bottom row: previous, next.
    static let zones = [
        Zone(title: "Volume", symbol: "speaker.wave.2.fill", kind: .slider, rect: CGRect(x: 0, y: 0.5, width: 0.5, height: 0.5)),
        Zone(title: "Play / Pause", symbol: "playpause.fill", kind: .button(.playPause), rect: CGRect(x: 0.5, y: 0.5, width: 0.5, height: 0.5)),
        Zone(title: "Previous", symbol: "backward.fill", kind: .button(.previous), rect: CGRect(x: 0, y: 0, width: 0.5, height: 0.5)),
        Zone(title: "Next", symbol: "forward.fill", kind: .button(.next), rect: CGRect(x: 0.5, y: 0, width: 0.5, height: 0.5)),
    ]

    static func zone(at p: CGPoint) -> Int {
        // CGRect.contains excludes the far edge, so a finger at x == 1 would fall through
        let q = CGPoint(x: min(max(p.x, 0), 0.999), y: min(max(p.y, 0), 0.999))
        return zones.firstIndex { $0.rect.contains(q) } ?? 0
    }

    /// Horizontal position of the finger inside the zone, 0...1.
    static func sliderValue(at p: CGPoint, zone: Int) -> Double {
        let r = zones[zone].rect
        return min(1, max(0, (p.x - r.minX) / r.width))
    }
}
