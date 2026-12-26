import SwiftUI

@Observable final class PadState {
    var zones: [Zone] = []
    var finger: CGPoint?
    var activeZone: Int?
    var levels: [Dial: Double] = [:]
    var stroke: [CGPoint] = []
    var message: String?
    var locked = false
    var page = 0
    var pages = 1
    /// While teaching a gesture: strokes drawn so far, nil otherwise.
    var recording: [[CGPoint]]?
    var mirror = false        // the pad is showing the camera
    let camera = Camera()
    var game: Runner?         // the pad is showing Bolt Run
    // What a click or drag with the pointer does. Set by the Controller.
    @ObservationIgnored var press: (ActionSpec) -> Void = { _ in }
    @ObservationIgnored var slide: (Dial, Double) -> Void = { _, _ in }
    @ObservationIgnored var turn: (Int) -> Void = { _ in }
    @ObservationIgnored var closeMirror: () -> Void = {}
    @ObservationIgnored var jump: () -> Void = {}
    @ObservationIgnored var closeGame: () -> Void = {}
}

/// Shared visual treatment for the floating pad and its auxiliary views.
enum PadAppearance {
    static let radius: CGFloat = 28
    static let tileRadius: CGFloat = 16
}

struct PadMaterial: View {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    let opacity: Double

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: PadAppearance.radius, style: .continuous)
        ZStack {
            if reduceTransparency {
                shape.fill(Color(nsColor: .windowBackgroundColor))
            } else {
                shape.fill(.regularMaterial)
                shape.fill(Color(nsColor: .windowBackgroundColor).opacity(0.16))
            }
        }
        .opacity(reduceTransparency ? 1 : opacity)
        .allowsHitTesting(false)
    }
}

struct PadView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var state: PadState

    var body: some View {
        GeometryReader { g in
            ZStack {
                ForEach(Array(state.zones.enumerated()), id: \.offset) { i, z in
                    let size = CGSize(width: z.rect.width * g.size.width - 8, height: z.rect.height * g.size.height - 8)
                    ZoneView(zone: z, active: state.activeZone == i, levels: state.levels)
                        .frame(width: size.width, height: size.height)
                        .contentShape(Rectangle())
                        .gesture(DragGesture(minimumDistance: 0)
                            .onChanged { v in
                                if case .slider(let s) = z.kind { state.slide(s, min(1, max(0, 1 - Double(v.location.y / size.height)))) }
                            }
                            .onEnded { v in
                                if case .button(let a) = z.kind, CGRect(origin: .zero, size: size).contains(v.location) { state.press(a) }
                            })
                        .position(x: z.rect.midX * g.size.width, y: (1 - z.rect.midY) * g.size.height)
                }
                Path { path in
                    let pts = state.stroke.map { CGPoint(x: $0.x * g.size.width, y: (1 - $0.y) * g.size.height) }
                    if let first = pts.first { path.move(to: first); pts.dropFirst().forEach { path.addLine(to: $0) } }
                }
                .stroke(Color.accentColor, style: StrokeStyle(lineWidth: 3.5, lineCap: .round, lineJoin: .round))
                .allowsHitTesting(false)
                if let m = state.message {
                    Text(m).font(.headline).foregroundStyle(.primary)
                        .padding(.horizontal, 12).padding(.vertical, 6)
                        .background(.regularMaterial, in: Capsule())
                        .allowsHitTesting(false)
                        .position(x: g.size.width / 2, y: (1 - (1 - Layout.top) / 2) * g.size.height)
                }
                if state.pages > 1 {
                    HStack(spacing: 0) {
                        ForEach(0..<state.pages, id: \.self) { i in
                            Circle().fill(Color.primary.opacity(i == state.page ? 0.85 : 0.25)).frame(width: 6, height: 6)
                                .padding(4).contentShape(Rectangle()).onTapGesture { state.turn(i) }
                                .accessibilityLabel("Page \(i + 1) of \(state.pages)")
                        }
                    }
                    .position(x: g.size.width / 2, y: Layout.top * g.size.height + 2)
                }
                if state.locked {
                    Image(systemName: "lock.fill").font(.caption2.weight(.semibold)).foregroundStyle(.secondary)
                        .allowsHitTesting(false)
                        .position(x: g.size.width - 10, y: 10)
                }
                if let f = state.finger {
                    Circle().fill(Color.accentColor).frame(width: 16, height: 16)
                        .overlay(Circle().strokeBorder(.white.opacity(0.9), lineWidth: 1.5))
                        .shadow(color: .black.opacity(0.22), radius: 3, y: 1)
                        .allowsHitTesting(false)
                        .position(x: f.x * g.size.width, y: (1 - f.y) * g.size.height)
                }
            }
        }
        .padding(12)
        .background { PadMaterial(opacity: Store.shared.config.opacity) }
        .overlay { if state.mirror { MirrorView(camera: state.camera).onTapGesture { state.closeMirror() } } }
        .overlay {
            if let game = state.game {
                RunnerView(game: game)
                    .clipShape(RoundedRectangle(cornerRadius: PadAppearance.radius, style: .continuous))
                    .onTapGesture { state.jump() }
                    .overlay(alignment: .topLeading) {
                        Button { state.closeGame() } label: {
                            Image(systemName: "xmark").font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(game.night ? Color.white : Color.black)
                                .frame(width: 26, height: 26)
                                .background((game.night ? Color.white : Color.black).opacity(0.10), in: Circle())
                        }
                            .buttonStyle(.plain).padding(10).accessibilityLabel("Close game")
                    }
            }
        }
        .overlay {
            RoundedRectangle(cornerRadius: PadAppearance.radius, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.14), lineWidth: 0.8)
                .allowsHitTesting(false)
        }
        // A full turn each way, so nothing ends up back to front.
        .rotation3DEffect(.degrees(state.mirror || state.game != nil ? 360 : 0), axis: (x: 0, y: 1, z: 0))
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.6), value: state.mirror || state.game != nil)
    }
}

struct ZoneView: View {
    let zone: Zone
    let active: Bool
    let levels: [Dial: Double]

    var body: some View {
        let tile = RoundedRectangle(cornerRadius: PadAppearance.tileRadius, style: .continuous)
        ZStack {
            tile.fill(Color.primary.opacity(zone.kind == .pad ? 0.05 : 0.08))
            if active { tile.fill(Color.accentColor.opacity(0.17)) }

            if case .slider(let s) = zone.kind {
                let level = levels[s] ?? 0
                GeometryReader { g in
                    Rectangle().fill(Color.accentColor.opacity(active ? 0.40 : 0.27))
                        .frame(width: zone.isVertical ? g.size.width : g.size.width * level,
                               height: zone.isVertical ? g.size.height * level : g.size.height)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
                }
                .clipShape(tile)
                VStack(spacing: 6) {
                    Image(systemName: zone.symbol).font(.system(size: 20, weight: .medium))
                    Text("\(Int(level * 100))%").font(.caption2.weight(.medium)).monospacedDigit()
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .accessibilityLabel("\(zone.title), \(Int(level * 100)) percent")
            } else if zone.kind == .pad {
                VStack(spacing: 5) {
                    Image(systemName: "scribble").font(.system(size: 22, weight: .light))
                    Text("Draw a shape here").font(.caption2)
                }
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                VStack(spacing: 4) {
                    Image(systemName: zone.symbol).font(.system(size: 19, weight: .medium))
                    Text(zone.title).font(.caption2.weight(.medium)).lineLimit(1).minimumScaleFactor(0.65)
                }
                .padding(.horizontal, 3)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .foregroundStyle(.primary)
        .overlay {
            tile.strokeBorder(active ? Color.accentColor.opacity(0.65) : Color.primary.opacity(0.08), lineWidth: 1)
                .allowsHitTesting(false)
        }
    }
}

/// The panel never becomes key, so the first click has to count.
private final class ClickThroughHostingView<Content: View>: NSHostingView<Content> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}

final class Overlay {
    private let panel: NSPanel
    private let state: PadState

    init(state: PadState) {
        self.state = state
        panel = NSPanel(contentRect: NSRect(x: 0, y: 0, width: 380, height: 270),
                        styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.level = .screenSaver
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        // Made once: replacing it on every touch frame would cancel a drag in progress.
        panel.contentView = ClickThroughHostingView(rootView: PadView(state: state))
    }

    /// Is this screen point on the visible pad?
    func contains(_ p: NSPoint) -> Bool { panel.isVisible && panel.frame.contains(p) }

    func show() {
        let c = Store.shared.config
        panel.setContentSize(NSSize(width: 380 * c.scale, height: 270 * c.scale))
        if let f = NSScreen.main?.visibleFrame {
            let x = switch c.placement { case .left: f.minX + 40; case .center: f.midX - panel.frame.width / 2; case .right: f.maxX - panel.frame.width - 40 }
            panel.setFrameOrigin(NSPoint(x: x, y: f.minY + 60))
        }
        panel.orderFrontRegardless()
    }

    func hide() { panel.orderOut(nil) }
}
