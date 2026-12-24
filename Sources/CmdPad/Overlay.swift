import SwiftUI

@Observable final class PadState {
    var finger: CGPoint?
    var activeZone: Int?
    var volume: Double = 0
}

struct PadView: View {
    var state: PadState

    var body: some View {
        GeometryReader { g in
            ZStack {
                ForEach(Array(Layout.zones.enumerated()), id: \.offset) { i, z in
                    ZoneView(zone: z, active: state.activeZone == i, volume: state.volume)
                        .frame(width: z.rect.width * g.size.width - 8, height: z.rect.height * g.size.height - 8)
                        .position(x: z.rect.midX * g.size.width, y: (1 - z.rect.midY) * g.size.height)
                }
                if let f = state.finger {
                    Circle().fill(.white).frame(width: 18, height: 18).shadow(radius: 4)
                        .position(x: f.x * g.size.width, y: (1 - f.y) * g.size.height)
                }
            }
        }
        .padding(12)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 24))
    }
}

struct ZoneView: View {
    let zone: Zone
    let active: Bool
    let volume: Double

    var body: some View {
        ZStack(alignment: .leading) {
            RoundedRectangle(cornerRadius: 14).fill(active ? Color.accentColor.opacity(0.45) : Color.white.opacity(0.12))
            if zone.kind == .slider {
                GeometryReader { g in
                    RoundedRectangle(cornerRadius: 14).fill(Color.accentColor.opacity(0.6)).frame(width: g.size.width * volume)
                }
            }
            VStack(spacing: 6) {
                Image(systemName: zone.symbol).font(.system(size: 28))
                Text(zone.kind == .slider ? "\(zone.title) \(Int(volume * 100))%" : zone.title).font(.caption)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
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
