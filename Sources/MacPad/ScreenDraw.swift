import SwiftUI

/// Draw on the whole screen with the trackpad: press and drag draws, Esc stops, ⌫ clears.
/// Meant for pointing things out while sharing your screen.
@Observable final class DrawState {
    var strokes: [[CGPoint]] = []
    var current: [CGPoint] = []
}

struct DrawView: View {
    var state: DrawState

    var body: some View {
        ZStack(alignment: .top) {
            Color.clear
            ForEach(Array((state.strokes + [state.current]).enumerated()), id: \.offset) { _, pts in
                Path { p in
                    if let f = pts.first { p.move(to: f); pts.dropFirst().forEach { p.addLine(to: $0) } }
                }
                .stroke(Color(red: 1, green: 0.25, blue: 0.2), style: StrokeStyle(lineWidth: 5, lineCap: .round, lineJoin: .round))
            }
            Label("Drawing · press and drag · ⌫ clear · esc stop", systemImage: "pencil.tip")
                .font(.caption.weight(.medium)).foregroundStyle(.primary)
                .padding(.horizontal, 14).padding(.vertical, 8)
                .background(.regularMaterial, in: Capsule())
                .overlay(Capsule().strokeBorder(Color.primary.opacity(0.12), lineWidth: 0.8))
                .shadow(color: .black.opacity(0.15), radius: 8, y: 3)
                .padding(.top, 40)
        }
        .ignoresSafeArea()
    }
}

final class ScreenDraw {
    let state = DrawState()
    private let panel: NSPanel

    init() {
        // shortcut: primary screen only; event coordinates and this frame share the same origin there
        let frame = NSScreen.screens.first?.frame ?? .zero
        panel = NSPanel(contentRect: frame, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.level = .screenSaver
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.ignoresMouseEvents = true
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        panel.contentView = NSHostingView(rootView: DrawView(state: state))
    }

    func show() { panel.setFrame(NSScreen.screens.first?.frame ?? .zero, display: true); panel.orderFrontRegardless() }
    func hide() { panel.orderOut(nil); clear() }
    func clear() { state.strokes = []; state.current = [] }

    func begin(_ p: CGPoint) { state.current = [p] }
    func move(_ p: CGPoint) { state.current.append(p) }
    func end() { if state.current.count > 1 { state.strokes.append(state.current) }; state.current = [] }
}
