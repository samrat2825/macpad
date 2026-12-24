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
            Text("Drawing · press and drag · ⌫ clear · esc stop")
                .font(.caption).foregroundStyle(.white).padding(.horizontal, 12).padding(.vertical, 6)
                .background(Color.black.opacity(0.6), in: Capsule()).padding(.top, 40)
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
