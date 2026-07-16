import XCTest

final class KeyboardDismissUITests: XCTestCase {
    @MainActor
    func testTapOutsideDismissesKeyboard() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-uitest"]
        app.launch()

        app.tabBars.buttons["Albums"].tap()
        app.buttons["newAlbumButton"].tap()

        let field = app.textFields["albumNameField"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()
        XCTAssertTrue(
            app.keyboards.firstMatch.waitForExistence(timeout: 5),
            "Keyboard should appear after tapping the album name field")

        // Tap the sheet title, i.e. anywhere outside the text field.
        app.staticTexts["newAlbumTitle"].tap()

        let gone = NSPredicate(format: "count == 0")
        expectation(for: gone, evaluatedWith: app.keyboards, handler: nil)
        waitForExpectations(timeout: 5)
    }
}
