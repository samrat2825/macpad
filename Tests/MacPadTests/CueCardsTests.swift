import XCTest
@testable import MacPad

final class CueCardsTests: XCTestCase {
    func testEmptyDeckHasOneSafePage() {
        XCTAssertEqual(CueCards.pages(" \n---\n\n---"), [""])
    }

    func testOnlyStandaloneDividersSplitCards() {
        XCTAssertEqual(CueCards.pages("Intro --- demo\r\n  --- \r\nQ&A\nThank you\n---"), ["Intro --- demo", "Q&A\nThank you"])
    }

    func testNotesActionRoundTrip() throws {
        let encoded = try JSONEncoder().encode(ActionSpec.presenterNotes)
        XCTAssertEqual(try JSONDecoder().decode(ActionSpec.self, from: encoded), .presenterNotes)
    }
}
