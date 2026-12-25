import XCTest
@testable import MacPad

final class RunnerTests: XCTestCase {
    private func play(_ game: inout Runner, seconds: Double, jumping: Bool) {
        for _ in 0..<Int(seconds * 60) {
            if jumping, !game.over, let next = game.obstacles.first(where: { $0.x + $0.width > Runner.playerX }),
               next.x - (Runner.playerX + Runner.playerWidth) < game.speed * 0.18 { game.jump() }
            game.step(1.0 / 60)
        }
    }

    func testStandingStillCrashesAndKeepsBest() {
        var game = Runner()
        play(&game, seconds: 20, jumping: false)
        XCTAssertTrue(game.over)
        let best = game.best
        XCTAssertGreaterThan(best, 0)
        game.jump()   // restart
        XCTAssertFalse(game.over)
        XCTAssertEqual(game.score, 0)
        XCTAssertEqual(game.best, best)
    }

    func testColoursSwapAtOneThousand() {
        var game = Runner()
        while game.score < 999 { play(&game, seconds: 0.1, jumping: true) }
        XCTAssertFalse(game.night)
        while game.score < 1000 { play(&game, seconds: 0.1, jumping: true) }
        XCTAssertTrue(game.night)
    }

    func testObstaclesKeepComingAndCanBeClearedAtTopSpeed() {
        var game = Runner()
        for _ in 0..<60 {   // 3 minutes, in 3 second slices: the longest gap is under 2 seconds
            var seen = false
            for _ in 0..<30 { play(&game, seconds: 0.1, jumping: true); seen = seen || !game.obstacles.isEmpty }
            XCTAssertTrue(seen)
        }
        XCTAssertFalse(game.over)
        XCTAssertEqual(game.speed, 180)
    }
}
