import XCTest
@testable import BEAT

final class InvitationDraftTests: XCTestCase {
    func testBlankAndShortDraftsCannotPublish() {
        XCTAssertFalse(InvitationDraft().isValid)
        XCTAssertFalse(InvitationDraft(title: "Coffee", body: " ", comforts: []).isValid)
    }

    func testComfortPreferencesAreOptionalAndRestricted() {
        XCTAssertTrue(InvitationDraft(title: "Quiet coffee", body: "A quiet cafe and a good conversation.", comforts: []).isValid)
        XCTAssertFalse(InvitationDraft(title: "Quiet coffee", body: "A quiet cafe and a good conversation.", comforts: ["Diagnosis"]).isValid)
    }

    func testServerCharacterLimitsIncludeUnicodeScalars() {
        let title = String(repeating: "☕", count: 100)
        XCTAssertTrue(InvitationDraft(title: title, body: "An unhurried coffee together.", comforts: []).isValid)
        XCTAssertFalse(InvitationDraft(title: title + "x", body: "An unhurried coffee together.", comforts: []).isValid)
        XCTAssertFalse(InvitationDraft(title: "Quiet coffee", body: String(repeating: "x", count: 601), comforts: []).isValid)
    }
}
