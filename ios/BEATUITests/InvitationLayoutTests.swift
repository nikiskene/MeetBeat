import XCTest

final class InvitationLayoutTests: XCTestCase {
    @MainActor
    func testInvitationLayoutsAndWelcome() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-invitationDesignPreview"]
        XCUIDevice.shared.orientation = .portrait
        app.launch()
        XCTAssertTrue(app.buttons["invitation.compose"].waitForExistence(timeout: 20))
        let prefix = app.frame.width >= 600 ? "expanded" : "compact"
        capture(app, name: "\(prefix)-portrait-light")
        XCUIDevice.shared.orientation = .landscapeLeft
        XCTAssertTrue(app.buttons["invitation.compose"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.descendants(matching: .any)["invitation.gallery.split"].waitForExistence(timeout: 15))
        capture(app, name: "\(prefix)-landscape-light")
        app.terminate()
        XCUIDevice.shared.orientation = .portrait
        app.launchArguments = ["-invitationDesignPreview", "-darkDesignPreview"]
        app.launch()
        XCTAssertTrue(app.buttons["invitation.compose"].waitForExistence(timeout: 15))
        capture(app, name: "\(prefix)-portrait-dark")
        app.terminate()
        app.launchArguments = ["-welcomeDesignPreview"]
        app.launch()
        XCTAssertTrue(app.buttons["Find your people"].firstMatch.waitForExistence(timeout: 15))
        capture(app, name: "\(prefix)-welcome")
    }
    @MainActor
    private func capture(_ app: XCUIApplication, name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
