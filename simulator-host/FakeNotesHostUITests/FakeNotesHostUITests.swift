import XCTest

final class FakeNotesHostUITests: XCTestCase {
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

    private func button(containing text: String, in app: XCUIApplication) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", text)).firstMatch
    }

    private func waitForCover(_ app: XCUIApplication) {
        let title = app.staticTexts["notes.title"]
        XCTAssertTrue(title.waitForExistence(timeout: 30), "Notes cover should appear")
        XCTAssertEqual(title.label, "Notes")
    }

    func test01NotesListShowsGlassNotesUI() {
        let app = launch()
        waitForCover(app)
        XCTAssertTrue(app.buttons["notes.compose"].exists)
        XCTAssertTrue(app.buttons["notes.folders"].exists)
        XCTAssertTrue(app.buttons["notes.more"].exists)
        for filter in ["All", "Pinned", "Photos", "Checklists"] {
            XCTAssertTrue(app.buttons["notes.filter.\(filter)"].exists, "Missing filter chip \(filter)")
        }
        XCTAssertTrue(button(containing: "Groceries", in: app).waitForExistence(timeout: 5))
        XCTAssertTrue(button(containing: "Homework", in: app).exists)
        attachScreenshot(app, named: "01-notes-list")

        app.buttons["notes.filter.Checklists"].tap()
        XCTAssertTrue(button(containing: "Groceries", in: app).waitForExistence(timeout: 5))
        XCTAssertFalse(button(containing: "Weekend plans", in: app).exists)
        attachScreenshot(app, named: "02-notes-filter-checklists")

        app.buttons["notes.filter.All"].tap()
        XCTAssertTrue(button(containing: "Weekend plans", in: app).waitForExistence(timeout: 5))
    }

    func test02ComposeNoteEditorAndDelete() {
        let app = launch()
        waitForCover(app)
        app.buttons["notes.compose"].tap()

        let title = app.descendants(matching: .any)["editor.title"]
        XCTAssertTrue(title.waitForExistence(timeout: 5), "Editor should open")
        attachScreenshot(app, named: "03-note-editor-empty")

        title.tap()
        title.typeText("Chemistry notes")

        app.buttons["editor.tool.checklist"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["editor.addChecklistItem"].exists)
        attachScreenshot(app, named: "04-note-editor-with-checklist")

        app.buttons["editor.tool.format"].tap()
        XCTAssertTrue(app.buttons["• List"].waitForExistence(timeout: 3), "Formatting popover should open")
        attachScreenshot(app, named: "05-formatting-popover")
        app.buttons["☑ Check"].tap()

        app.buttons["editor.back"].tap()
        XCTAssertTrue(button(containing: "Chemistry notes", in: app).waitForExistence(timeout: 5), "New note should appear in the list")
        attachScreenshot(app, named: "06-notes-list-after-compose")

        button(containing: "Chemistry notes", in: app).tap()
        let delete = app.buttons["editor.tool.delete"]
        XCTAssertTrue(delete.waitForExistence(timeout: 5))
        delete.tap()
        XCTAssertTrue(app.staticTexts["notes.title"].waitForExistence(timeout: 5))
        XCTAssertFalse(button(containing: "Chemistry notes", in: app).waitForExistence(timeout: 1))
        attachScreenshot(app, named: "07-notes-list-after-delete")
    }

    func test03FoldersDrillInAndSettings() {
        let app = launch()
        waitForCover(app)
        app.buttons["notes.folders"].tap()
        XCTAssertTrue(app.buttons["folder.row.All"].waitForExistence(timeout: 5), "Folders sheet should open")
        XCTAssertTrue(app.buttons["folder.row.School"].exists)
        attachScreenshot(app, named: "08-folders-sheet")

        app.segmentedControls.buttons["Settings"].tap()
        XCTAssertTrue(app.secureTextFields["settings.phrase"].waitForExistence(timeout: 5), "Secret trigger settings should show")
        XCTAssertTrue(app.staticTexts["SECRET TRIGGER"].exists)
        attachScreenshot(app, named: "09-settings-secret-trigger")

        app.segmentedControls.buttons["Folders"].tap()
        app.buttons["folder.row.School"].tap()
        let title = app.staticTexts["notes.title"]
        XCTAssertTrue(title.waitForExistence(timeout: 5))
        XCTAssertEqual(title.label, "School")
        XCTAssertTrue(app.buttons["notes.backToFolders"].exists)
        XCTAssertTrue(button(containing: "Homework", in: app).waitForExistence(timeout: 5))
        XCTAssertFalse(button(containing: "Groceries", in: app).exists)
        attachScreenshot(app, named: "10-folder-school")

        app.buttons["notes.backToFolders"].tap()
        XCTAssertTrue(title.waitForExistence(timeout: 5))
        XCTAssertEqual(title.label, "Notes")
    }
}
