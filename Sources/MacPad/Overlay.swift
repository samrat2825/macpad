import SwiftUI

@Observable final class PadState {
    var finger: CGPoint?
    var activeZone: Int?
    var levels: [Slider: Double] = [:]
    var stroke: [CGPoint] = []
    var message: String?
}

struct PadView: View {
    var state: PadState

    var body: some View {
        GeometryReader { g in
            ZStack {
                ForEach(Array(Layout.zones.enumerated()), id: \.offset) { i, z in
                    ZoneView(zone: z, active: state.activeZone == i, levels: state.levels)
                        .frame(width: z.rect.width * g.size.width - 8, height: z.rect.height * g.size.height - 8)
                        .position(x: z.rect.midX * g.size.width, y: (1 - z.rect.midY) * g.size.height)
                }
                Path { path in
                    let pts = state.stroke.map { CGPoint(x: $0.x * g.size.width, y: (1 - $0.y) * g.size.height) }
                    if let first = pts.first { path.move(to: first); pts.dropFirst().forEach { path.addLine(to: $0) } }
                }
                .stroke(Color.yellow, style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round))
                if let m = state.message {
                    Text(m).font(.title2.bold()).foregroundStyle(.white)
                        .position(x: g.size.width / 2, y: (1 - (1 - Layout.top) / 2) * g.size.height)
                }
                if let f = state.finger {
                    Circle().fill(.white).frame(width: 18, height: 18).shadow(radius: 4)
                        .position(x: f.x * g.size.width, y: (1 - f.y) * g.size.height)
                }
            }
        }
        .padding(12)
        .background(Color.black.opacity(0.6), in: RoundedRectangle(cornerRadius: 24))   // readable on light and dark screens
    }
}

struct ZoneView: View {
    let zone: Zone
    let active: Bool
    let levels: [Slider: Double]

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            RoundedRectangle(cornerRadius: 14).fill(active ? Color.accentColor.opacity(0.45) : Color.white.opacity(zone.kind == .pad ? 0.08 : 0.18))
            if case .slider(let s) = zone.kind {
                let level = levels[s] ?? 0
                GeometryReader { g in
                    RoundedRectangle(cornerRadius: 14).fill(Color.accentColor.opacity(0.6))
                        .frame(width: zone.isVertical ? g.size.width : g.size.width * level,
                               height: zone.isVertical ? g.size.height * level : g.size.height)
                        .frame(maxHeight: .infinity, alignment: .bottom)
                }
                VStack(spacing: 6) {
                    Image(systemName: zone.symbol).font(.system(size: 20))
                    Text("\(Int(level * 100))%").font(.caption2)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if zone.kind == .pad {
                Text("Draw ○ Mission Control · Z Undo · ✓ Notes").font(.caption2).opacity(0.6)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom).padding(.bottom, 6)
            } else {
                VStack(spacing: 4) {
                    Image(systemName: zone.symbol).font(.system(size: 22))
                    Text(zone.title).font(.caption2).lineLimit(1).minimumScaleFactor(0.7)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .foregroundStyle(.white)
    }
}

final class Overlay {
    private let panel: NSPanel

    init(state: PadState) {
        panel = NSPanel(contentRect: NSRect(x: 0, y: 0, width: 380, height: 270),
                        styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.level = .screenSaver
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.ignoresMouseEvents = true
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.contentView = NSHostingView(rootView: PadView(state: state))
    }

    func show() {
        if let f = NSScreen.main?.visibleFrame {
            panel.setFrameOrigin(NSPoint(x: f.midX - panel.frame.width / 2, y: f.minY + 60))
        }
        panel.orderFrontRegardless()
    }

    func hide() { panel.orderOut(nil) }
}
