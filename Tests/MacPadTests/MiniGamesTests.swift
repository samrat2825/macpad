import XCTest
@testable import MacPad

final class MiniGamesTests: XCTestCase {
    func testRepeatedPicksAndMismatch() {
        var board = PairsBoard(cards: ["a", "b", "a", "b"])
        board.pick(0)
        board.pick(0)
        XCTAssertEqual(board.attempts, 0)
        board.pick(1)
        XCTAssertEqual(board.selected, [0, 1])
        board.pick(2)
        board.pick(0)
        board.pick(2)
        XCTAssertEqual(board.matched, Set([0, 2]))
        XCTAssertEqual(board.attempts, 2)
        XCTAssertTrue(board.selected.isEmpty)
    }

    func testCornerDoesNotWrap() {
        var board = LightsBoard(scramble: [2])
        XCTAssertEqual(board.lit, Set([1, 2, 5]))
        XCTAssertEqual(board.moves, 0)
        board.press(2)
        XCTAssertTrue(board.lit.isEmpty)
        XCTAssertEqual(board.moves, 1)
    }

    func testReverseScramble() {
        var board = LightsBoard(scramble: [0, 3, 4, 8])
        for i in [8, 4, 3, 0] { board.press(i) }
        XCTAssertTrue(board.lit.isEmpty)
    }
}
