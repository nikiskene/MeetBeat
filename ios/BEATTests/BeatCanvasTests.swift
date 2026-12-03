import XCTest
@testable import BEAT

final class BeatCanvasTests: XCTestCase {
    func testCompactSpaceAndMultitaskingUseFocusedCards() {
        XCTAssertEqual(BeatCanvasMode.resolve(CGSize(width: 390, height: 760)), .compact)
        XCTAssertEqual(BeatCanvasMode.resolve(CGSize(width: 360, height: 900)), .compact)
    }
    func testExpandedTallSpaceUsesSpaciousGallery() {
        XCTAssertEqual(BeatCanvasMode.resolve(CGSize(width: 700, height: 900)), .spacious)
    }
    func testExpandedWideSpaceUsesListAndContext() {
        XCTAssertEqual(BeatCanvasMode.resolve(CGSize(width: 960, height: 600)), .split)
    }
    func testAccessibilityTextAlwaysGetsFullWidth() {
        XCTAssertEqual(BeatCanvasMode.resolve(CGSize(width: 960, height: 600), accessibilityText: true), .compact)
    }
}
