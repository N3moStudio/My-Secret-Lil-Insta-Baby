import XCTest

final class FakeNotesHostUnlockUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    private func launch(phrase: String? = nil) -> XCUIApplication {
        let app = XCUIApplication()
        if let phrase {
            app.launchEnvironment["FAKE_NOTES_TEST_PHRASE"] = phrase
        }
        app.launch()
        return app
    }

    private func attachScreenshot(_ app: XCUIApplication, named name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func waitForCover(_ app: XCUIApplication) {
        let title = app.staticTexts["notes.title"]
        XCTAssertTrue(title.waitForExistence(timeout: 30), "Notes cover should appear")
        XCTAssertEqual(title.label, "Notes")
    }

    private func waitForUnlock(_ app: XCUIApplication, timeout: TimeInterval = 8) {
        let status = app.staticTexts["unlock.status"]
        XCTAssertTrue(status.waitForExistence(timeout: timeout), "Cover should unlock")
        XCTAssertEqual(status.label, "UNLOCKED")
    }

    func test04TripleTapTitleUnlocks() {
        let app = launch()
        waitForCover(app)
        attachScreenshot(app, named: "11-cover-before-triple-tap")
        let title = app.staticTexts["notes.title"]
        for _ in 0..<3 {
            title.tap(withNumberOfTaps: 3, numberOfTouches: 1)
            if app.staticTexts["unlock.status"].waitForExistence(timeout: 2) { break }
        }
        waitForUnlock(app)
        attachScreenshot(app, named: "12-unlocked-by-triple-tap")
    }

    func test05CornerHoldOnComposeUnlocks() {
        let app = launch()
        waitForCover(app)
        let compose = app.buttons["notes.compose"]
        attachScreenshot(app, named: "13-cover-before-corner-hold")
        for _ in 0..<2 {
            compose.press(forDuration: 1.5)
            if app.staticTexts["unlock.status"].waitForExistence(timeout: 2) { break }
        }
        waitForUnlock(app)
        attachScreenshot(app, named: "14-unlocked-by-corner-hold")
    }

    func test06TypingSecretPhraseUnlocks() {
        let app = launch(phrase: "lumen")
        waitForCover(app)
        app.buttons["notes.compose"].tap()
        let body = app.descendants(matching: .any)["editor.body"]
        XCTAssertTrue(body.waitForExistence(timeout: 5), "Editor body should exist")
        attachScreenshot(app, named: "15-editor-before-secret-phrase")
        body.tap()
        body.typeText("lumen")
        waitForUnlock(app)
        attachScreenshot(app, named: "16-unlocked-by-secret-phrase")
    }
}
