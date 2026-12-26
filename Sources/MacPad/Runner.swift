import SwiftUI

/// Bolt Run: a robot jumps crates, cones, rolling gears and drones that keep coming faster. The field is 100 units wide.
struct Runner {
    enum Kind: CaseIterable {
        case crate, cone, gear, drone

        var width: Double { switch self { case .crate, .drone: 7; case .cone: 5; case .gear: 6.5 } }
        var from: Int { switch self { case .crate, .cone: 0; case .gear: 150; case .drone: 300 } }   // score it first shows at
    }

    /// `height` is how high the robot's feet must be to clear it.
    struct Obstacle { var x: Double; let kind: Kind; let height: Double; var width: Double { kind.width } }

    static let playerX = 10.0, playerWidth = 7.0, playerHeight = 10.0
    private static let jumpSpeed = 95.0, gravity = 300.0

    private(set) var y = 0.0            // feet above the ground
    private(set) var obstacles: [Obstacle] = []
    private(set) var distance = 0.0
    private(set) var over = false
    private(set) var landedAt = -100.0   // distance at the last landing, for the dust
    private(set) var best: Int
    private var velocity = 0.0
    private var untilNext = 60.0        // ground still to run before the next obstacle

    var score: Int { Int(distance / 5) }
    var night: Bool { score / 1000 % 2 == 1 }   // white on black from 1000, day again at 2000, and so on
    var speed: Double { min(45 + Double(score) * 0.09, 180) }   // tops out at score 1500

    init(best: Int = 0) { self.best = best }

    /// Jumps from the ground; after a crash, starts again.
    mutating func jump() {
        if over { self = Runner(best: best) }
        else if y == 0 { velocity = Runner.jumpSpeed }
    }

    mutating func step(_ dt: Double) {
        guard !over else { return }
        velocity -= Runner.gravity * dt
        let wasAirborne = y > 0
        y = max(0, y + velocity * dt)
        if y == 0 { velocity = 0 }
        if wasAirborne && y == 0 { landedAt = distance }
        distance += speed * dt
        for i in obstacles.indices { obstacles[i].x -= speed * dt }
        obstacles.removeAll { $0.x + $0.width < 0 }
        // Counted in ground run, not screen space: at speed a gap is longer than the screen.
        untilNext -= speed * dt
        if untilNext <= 0 {
            let kind = Kind.allCases.filter { score >= $0.from }.randomElement()!
            let height: Double = switch kind { case .gear: kind.width; case .drone: 9.5; case .crate, .cone: .random(in: 6...11) }
            obstacles.append(Obstacle(x: 100, kind: kind, height: height))
            // Seconds between obstacles, shrinking with speed. A jump lasts 0.63, so even the shortest can be cleared.
            let tight = (speed - 45) / 135
            untilNext = kind.width + speed * .random(in: (0.9 - 0.15 * tight)...(1.5 - 0.4 * tight))
        }
        // A unit of grace on every side, so a near miss feels like one.
        if obstacles.contains(where: { $0.x + 1 < Runner.playerX + Runner.playerWidth - 1 && $0.x + $0.width - 1 > Runner.playerX + 1 && y < $0.height - 1 }) {
            over = true
            best = max(best, score)
        }
    }
}

struct RunnerView: View {
    let game: Runner

    var body: some View {
        Canvas { c, size in
            let u = size.width / 100, ground = size.height * 0.78
            let ink: Color = game.night ? .white : .black, paper: Color = game.night ? .black : .white
            func box(_ x: Double, _ above: Double, _ w: Double, _ h: Double) -> CGRect {
                CGRect(x: x * u, y: ground - (above + h) * u, width: w * u, height: h * u)
            }
            func fill(_ r: CGRect, _ colour: Color? = nil, radius: Double = 0.8) {
                c.fill(Path(roundedRect: r, cornerRadius: radius * u, style: .continuous), with: .color(colour ?? ink))
            }
            c.fill(Path(CGRect(origin: .zero, size: size)), with: .color(paper))
            fill(CGRect(x: 0, y: ground, width: size.width, height: 1.5), radius: 0)
            for i in 0..<8 {   // pebbles, scrolling with the ground
                let x = 100 - (game.distance + Double(i) * 13).truncatingRemainder(dividingBy: 104)
                fill(CGRect(x: x * u, y: ground + Double(3 + i % 3 * 2) * u, width: Double(1 + i % 2) * u, height: 1.5), radius: 0)
            }
            if game.night {   // a crescent moon and a few stars that twinkle
                fill(box(70, 36, 6, 6), radius: 3); fill(box(72, 37.5, 6, 6), paper, radius: 3)
                for i in 0..<7 where (Int(game.distance / 40) + i) % 5 != 0 {
                    fill(box(Double((i * 29 + 11) % 96), Double(28 + (i * 11) % 17), 0.6, 0.6), radius: 0.3)
                }
            }
            if game.score >= 500 && !game.over {   // speed lines once it gets quick
                for i in 0..<4 {
                    let x = 100 - (game.distance * 1.6 + Double(i) * 31).truncatingRemainder(dividingBy: 124)
                    fill(box(x, Double(18 + i * 7 % 17), 6, 0.3), ink.opacity(0.35), radius: 0)
                }
            }
            for o in game.obstacles {
                switch o.kind {
                case .cone:
                    var p = Path()
                    p.addLines([CGPoint(x: o.x * u, y: ground), CGPoint(x: (o.x + o.width / 2) * u, y: ground - o.height * u), CGPoint(x: (o.x + o.width) * u, y: ground)])
                    c.fill(p, with: .color(ink))
                    fill(box(o.x + o.width * 0.28, o.height * 0.38, o.width * 0.44, 0.8), paper, radius: 0)
                case .crate:   // the tall ones are two stacked
                    let count = o.height > 8.5 ? 2 : 1, h = o.height / Double(count)
                    for i in 0..<count {
                        fill(box(o.x, Double(i) * h + 0.2, o.width, h - 0.2))
                        fill(box(o.x + 1.2, (Double(i) + 0.5) * h - 0.3, o.width - 2.4, 0.8), paper, radius: 0)
                    }
                case .gear:    // rolls towards you
                    let r = o.width / 2 * u, centre = CGPoint(x: o.x * u + r, y: ground - r), turn = -o.x / (o.width / 2)
                    for i in 0..<8 {
                        let a = turn + Double(i) * .pi / 4
                        var tooth = Path()
                        tooth.addLines([centre, CGPoint(x: centre.x + cos(a) * r, y: centre.y + sin(a) * r)])
                        c.stroke(tooth, with: .color(ink), style: StrokeStyle(lineWidth: 1.4 * u, lineCap: .round))
                    }
                    fill(box(o.x + 1.1, 1.1, o.width - 2.2, o.width - 2.2), radius: (o.width - 2.2) / 2)
                    fill(box(o.x + o.width / 2 - 0.7, o.width / 2 - 0.7, 1.4, 1.4), paper, radius: 0.7)
                case .drone:   // hovers and bobs, its rotors flickering
                    let bob = sin(game.distance / 4) * 0.6
                    fill(box(o.x + 1, 4.5 + bob, o.width - 2, 3.5), radius: 1.5)
                    fill(box(o.x + 2, 5.6 + bob, 1.2, 1.2), paper, radius: 0.6)
                    let blade = Int(game.distance / 2) % 2 == 0 ? 3.0 : 1.4
                    for side in [1.2, o.width - 1.2] {
                        fill(box(o.x + side - 0.2, 8 + bob, 0.4, 1), radius: 0)
                        fill(box(o.x + side - blade / 2, 9 + bob, blade, 0.5), radius: 0.2)
                    }
                    fill(box(o.x + 1.5, 0, o.width - 3, 0.3), ink.opacity(0.25), radius: 0)   // shadow
                }
            }
            let sinceLanding = game.distance - game.landedAt
            if sinceLanding < 8 && !game.over {   // a puff of dust
                for i in 0..<3 {
                    let size = 1.6 - Double(i) * 0.4
                    fill(box(Runner.playerX - Double(i) * 1.8 - sinceLanding * 0.6, sinceLanding * 0.15 * Double(i + 1), size, size), ink.opacity(1 - sinceLanding / 8), radius: size / 2)
                }
            }
            // The robot: antenna, head with one eye, body, and legs that alternate while it runs.
            let x = Runner.playerX, y = game.y, stride = Int(game.distance / 4) % 2 == 0 && y == 0
            fill(box(x + 3.2, y + 9, 0.6, 1.6)); fill(box(x + 2.7, y + 10.2, 1.6, 1.4))
            fill(box(x + 1, y + 5.2, 6, 4)); fill(box(x + 4.6, y + 6.6, 1.4, 1.4), paper, radius: 0.7)
            fill(box(x, y + 2, 6, 3))
            fill(box(x + 1, y + (stride ? 0.8 : 0), 1.4, 2.2)); fill(box(x + 3.8, y + (stride ? 0 : 0.8), 1.4, 2.2))

            if game.over {   // a burst where it hit
                for i in 0..<8 {
                    let a = Double(i) * .pi / 4, centre = CGPoint(x: (x + 7) * u, y: ground - (y + 6) * u)
                    var ray = Path()
                    ray.addLines([CGPoint(x: centre.x + cos(a) * 3 * u, y: centre.y + sin(a) * 3 * u), CGPoint(x: centre.x + cos(a) * 5.5 * u, y: centre.y + sin(a) * 5.5 * u)])
                    c.stroke(ray, with: .color(ink), style: StrokeStyle(lineWidth: 0.6 * u, lineCap: .round))
                }
            }

            func label(_ s: String, size: Double, at p: CGPoint, anchor: UnitPoint = .center, design: Font.Design = .rounded) {
                c.draw(Text(s).font(.system(size: size, weight: .semibold, design: design)).foregroundColor(ink), at: p, anchor: anchor)
            }
            // Every hundred the score blinks and says so.
            let milestone = game.score >= 100 && game.score % 100 < 15 && !game.over
            if !milestone || game.score % 6 < 3 {
                label(String(format: "HI %05d  %05d", max(game.best, game.score), game.score), size: 3.4 * u, at: CGPoint(x: size.width - 4 * u, y: 6 * u), anchor: .trailing, design: .monospaced)
            }
            if milestone { label("★ \(game.score / 100 * 100)", size: 3 * u, at: CGPoint(x: size.width - 4 * u, y: 11 * u), anchor: .trailing) }
            if game.over {
                label("Game Over", size: 6 * u, at: CGPoint(x: size.width / 2, y: size.height * 0.32))
                label("Space to run again", size: 3.2 * u, at: CGPoint(x: size.width / 2, y: size.height * 0.44))
            } else if game.score < 20 {
                label("Space to jump · Esc to close", size: 3.2 * u, at: CGPoint(x: size.width / 2, y: size.height * 0.3))
            }
        }
        .accessibilityLabel("Bolt Run, score \(game.score)")
    }
}
