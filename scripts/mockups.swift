// Renders README mockups and the demo GIF frames from the app's real views. Run: scripts/mockups.sh
import SwiftUI

struct Desk<Content: View>: View {
    let caption: String
    let content: Content
    init(_ caption: String, @ViewBuilder content: () -> Content) { self.caption = caption; self.content = content() }
    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(red: 0.35, green: 0.55, blue: 0.85), Color(red: 0.75, green: 0.45, blue: 0.7)], startPoint: .topLeading, endPoint: .bottomTrailing)
            VStack(spacing: 0) {
                HStack(spacing: 8) {
                    ForEach(0..<3) { _ in Circle().fill(.white.opacity(0.5)).frame(width: 12, height: 12) }
                    Spacer()
                }.padding(14)
                Spacer()
            }
            .background(Color.white.opacity(0.9))
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .padding(.horizontal, 60).padding(.top, 50).padding(.bottom, 40)
            content
            VStack { Spacer(); Text(caption).font(.system(size: 14, weight: .medium)).foregroundStyle(.white).padding(.bottom, 12) }
        }
        .frame(width: 720, height: 450)
    }
}

@MainActor func png(_ view: some View, _ name: String) {
    let r = ImageRenderer(content: view)
    r.scale = 2
    let rep = NSBitmapImageRep(cgImage: r.cgImage!)
    try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "docs/\(name).png"))
    print("docs/\(name).png")
}

func pad(_ state: PadState) -> some View {
    PadView(state: state).frame(width: 380, height: 270).offset(y: 60)
}

@main @MainActor struct Mockups {
    static func main() {
    // 1. Hero: finger on the volume slider.
    let hero = PadState()
    hero.levels = [.brightness: 0.7, .volume: 0.55]
    hero.finger = CGPoint(x: 0.93, y: 0.43)
    hero.activeZone = 1
    png(Desk("Hold Right ⌘ and slide a finger on the right edge: volume") { pad(hero) }, "hero")

    // 2. Shape: a circle drawn in the middle.
    let shape = PadState()
    shape.levels = [.brightness: 0.7, .volume: 0.55]
    shape.stroke = (0...40).map { CGPoint(x: 0.5 + 0.22 * cos(Double($0) / 40 * 2 * .pi), y: 0.4 + 0.25 * sin(Double($0) / 40 * 2 * .pi)) }
    shape.message = "Circle"
    shape.activeZone = Layout.zones.count - 1
    png(Desk("Draw a circle in the middle: Mission Control") { pad(shape) }, "shapes")

    // 3. Screen drawing.
    let draw = DrawState()
    draw.strokes = [[CGPoint(x: 150, y: 150), CGPoint(x: 230, y: 120), CGPoint(x: 330, y: 160), CGPoint(x: 410, y: 130)],
                    (0...40).map { CGPoint(x: 520 + 60 * cos(Double($0) / 40 * 2 * .pi), y: 260 + 45 * sin(Double($0) / 40 * 2 * .pi)) }]
    png(Desk("Draw on Screen: press and drag to draw over anything, esc to stop") { DrawView(state: draw).frame(width: 720, height: 450) }, "screen-draw")

    // 4. GIF frames: slide the volume up, then draw a circle.
    let anim = PadState()
    anim.levels = [.brightness: 0.7, .volume: 0.2]
    var frames = 0
    func frame(_ caption: String) {
        let r = ImageRenderer(content: Desk(caption) { pad(anim) })
        r.scale = 1
        let rep = NSBitmapImageRep(cgImage: r.cgImage!)
        try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: String(format: "build/gif/f%03d.png", frames)))
        frames += 1
    }
    try? FileManager.default.createDirectory(atPath: "build/gif", withIntermediateDirectories: true)
    for _ in 0..<6 { frame("Hold Right ⌘…") }
    for i in 0...20 {
        let y = 0.1 + 0.6 * Double(i) / 20
        anim.finger = CGPoint(x: 0.93, y: y); anim.activeZone = 1; anim.levels[.volume] = Layout.sliderValue(at: anim.finger!, zone: 1)
        frame("Slide on the right edge: volume")
    }
    anim.finger = nil; anim.activeZone = nil
    for _ in 0..<4 { frame("Slide on the right edge: volume") }
    for i in 0...30 {
        let t = Double(i) / 30 * 2 * .pi
        let p = CGPoint(x: 0.5 + 0.22 * cos(t), y: 0.4 + 0.25 * sin(t))
        anim.stroke.append(p); anim.finger = p; anim.activeZone = Layout.zones.count - 1
        frame("Draw a circle in the middle")
    }
    anim.message = "Circle"; anim.finger = nil
    for _ in 0..<8 { frame("Circle → Mission Control") }
    anim.stroke = []; anim.message = nil; anim.activeZone = nil
    for _ in 0..<6 { frame("Let go, and it's a trackpad again") }
    print("\(frames) gif frames")
    }
}
