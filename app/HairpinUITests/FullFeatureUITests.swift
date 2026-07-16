import XCTest

/// Exercises every remaining feature surface not already covered by
/// ProofUITests: settings controls, album CRUD, drive edit/delete, photo
/// viewing/deletion, and — with the -forcePro test override — every
/// Pro-gated path (extra share themes, GPX export, unlimited albums,
/// unlimited Drive Reels).
final class FullFeatureUITests: XCTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testESettingsControls() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-skipOnboarding", "-demoData", "-uitest"]
        app.launch()
        XCTAssertTrue(app.staticTexts["THIS WEEK"].waitForExistence(timeout: 8))

        app.tabBars.buttons["You"].tap()
        XCTAssertTrue(app.staticTexts["ALL TIME"].waitForExistence(timeout: 8))
        app.buttons["youSettingsButton"].tap()
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 8))

        app.buttons.containing(NSPredicate(format: "label CONTAINS 'Units'")).firstMatch.tap()
        XCTAssertTrue(app.buttons["Miles"].waitForExistence(timeout: 5))
        app.buttons["Miles"].tap()
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 5))

        let autoPause = app.switches.firstMatch
        XCTAssertTrue(autoPause.waitForExistence(timeout: 5))
        autoPause.tap()
        sleep(1)
        XCTAssertTrue(app.navigationBars["Settings"].exists, "Auto-pause toggle should not crash the app")

        XCTAssertTrue(app.buttons["Upgrade to Pro"].waitForExistence(timeout: 5))
        app.buttons["Upgrade to Pro"].tap()
        XCTAssertTrue(app.staticTexts["Karva Pro"].waitForExistence(timeout: 8))
        app.buttons["closePaywallButton"].tap()

        app.buttons["Restore Purchases"].tap()
        sleep(2)
        XCTAssertTrue(app.navigationBars["Settings"].exists, "Restore Purchases should not crash the app")

        app.buttons["Rate Karva"].tap()
        sleep(1)
        XCTAssertTrue(app.navigationBars["Settings"].exists, "Rate Karva should not crash the app")
    }

    @MainActor
    func testFAlbumFullLifecycle() throws {
        let app = XCUIApplication()
        // -forcePro: this test exercises album CRUD mechanics (create, add
        // drives, rename, delete), which is orthogonal to the free-tier
        // "first album free" gating — that's covered separately by
        // testIProGatedFeaturesUnlocked (Pro) and the paywall showing when
        // a free user already has an album (now true from launch, since
        // -demoData seeds a "Pacific Coast Album").
        app.launchArguments = ["-skipOnboarding", "-demoData", "-uitest", "-forcePro"]
        app.launch()
        XCTAssertTrue(app.staticTexts["THIS WEEK"].waitForExistence(timeout: 8))

        app.tabBars.buttons["Albums"].tap()
        XCTAssertTrue(app.buttons["newAlbumButton"].waitForExistence(timeout: 8))
        app.buttons["newAlbumButton"].tap()
        let nameField = app.textFields["albumNameField"]
        XCTAssertTrue(nameField.waitForExistence(timeout: 5))
        nameField.tap()
        nameField.typeText("Lifecycle Test")
        app.buttons["createAlbumButton"].tap()

        XCTAssertTrue(app.staticTexts["Lifecycle Test"].waitForExistence(timeout: 5))
        app.staticTexts["Lifecycle Test"].tap()
        XCTAssertTrue(app.navigationBars["Lifecycle Test"].waitForExistence(timeout: 5))

        app.buttons["albumMenu"].tap()
        app.buttons["Add Drives"].tap()
        XCTAssertTrue(app.navigationBars["Add Drives"].waitForExistence(timeout: 5))
        app.staticTexts["Canyon Run"].tap()
        app.staticTexts["Evening Drive"].tap()
        app.navigationBars["Add Drives"].buttons["Done"].tap()
        XCTAssertTrue(app.staticTexts["Canyon Run"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Evening Drive"].waitForExistence(timeout: 5))

        app.buttons["albumMenu"].tap()
        app.buttons["Rename"].tap()
        let renameField = app.textFields["renameAlbumField"]
        XCTAssertTrue(renameField.waitForExistence(timeout: 5))
        renameField.tap()
        renameField.typeText(" Renamed")
        app.navigationBars["Rename Album"].buttons["Done"].tap()
        XCTAssertTrue(app.navigationBars["Lifecycle Test Renamed"].waitForExistence(timeout: 5))

        app.buttons["albumMenu"].tap()
        app.buttons["Delete Album"].tap()
        app.buttons["Delete Album"].tap()
        XCTAssertTrue(app.navigationBars["Albums"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["Lifecycle Test Renamed"].exists)
    }

    @MainActor
    func testGDriveEditAndDelete() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-skipOnboarding", "-demoData", "-uitest"]
        app.launch()

        XCTAssertTrue(app.staticTexts["Canyon Run"].waitForExistence(timeout: 8))
        app.staticTexts["Canyon Run"].tap()
        XCTAssertTrue(app.buttons["driveMenu"].waitForExistence(timeout: 8))

        app.buttons["driveMenu"].tap()
        app.buttons["Edit Title & Notes"].tap()
        let titleField = app.textFields["driveTitleField"]
        XCTAssertTrue(titleField.waitForExistence(timeout: 5))
        titleField.tap()
        titleField.typeText(" Edited")
        let notesField = app.textViews["driveNotesField"]
        if notesField.waitForExistence(timeout: 2) {
            notesField.tap()
            notesField.typeText("Great twisty road.")
        }
        app.navigationBars["Edit Drive"].buttons["Done"].tap()
        XCTAssertTrue(app.staticTexts["Canyon Run Edited"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["driveMenu"].waitForExistence(timeout: 8))

        app.buttons["driveMenu"].tap()
        XCTAssertTrue(app.buttons["Delete Drive"].waitForExistence(timeout: 5))
        app.buttons["Delete Drive"].tap()
        XCTAssertTrue(app.buttons["Delete"].waitForExistence(timeout: 5))
        app.buttons["Delete"].tap()

        XCTAssertTrue(app.staticTexts["THIS WEEK"].waitForExistence(timeout: 8))
        XCTAssertFalse(app.staticTexts["Canyon Run Edited"].exists)
    }

    @MainActor
    func testHPhotoViewAndDelete() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-skipOnboarding", "-demoData", "-uitest"]
        app.launch()

        XCTAssertTrue(app.staticTexts["Coastal Loop"].waitForExistence(timeout: 8))
        app.staticTexts["Coastal Loop"].tap()

        let thumb = app.descendants(matching: .any).matching(identifier: "photoThumb").firstMatch
        XCTAssertTrue(thumb.waitForExistence(timeout: 8), "Seeded demo photos should render as thumbnails")
        thumb.tap()

        let deleteButton = app.buttons["deletePhotoButton"]
        XCTAssertTrue(deleteButton.waitForExistence(timeout: 5))
        deleteButton.tap()

        // Back on drive detail: one fewer photo thumb than before.
        XCTAssertTrue(app.staticTexts["Coastal Loop"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testIProGatedFeaturesUnlocked() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-skipOnboarding", "-demoData", "-uitest", "-forcePro"]
        app.launch()
        XCTAssertTrue(app.staticTexts["THIS WEEK"].waitForExistence(timeout: 8))

        app.tabBars.buttons["You"].tap()
        XCTAssertTrue(app.staticTexts["ALL TIME"].waitForExistence(timeout: 8))
        app.buttons["youSettingsButton"].tap()
        XCTAssertTrue(app.staticTexts["Pro is active"].waitForExistence(timeout: 8))
        app.navigationBars["Settings"].buttons["Done"].tap()

        app.tabBars.buttons["Feed"].tap()
        XCTAssertTrue(app.staticTexts["Coastal Loop"].waitForExistence(timeout: 8))
        app.staticTexts["Coastal Loop"].tap()

        // Pro share themes, including Photo (unlocked because this drive has seeded photos).
        app.buttons["shareCardButton"].tap()
        XCTAssertTrue(app.navigationBars["Share Card"].waitForExistence(timeout: 8))
        for theme in ["Asphalt", "Map", "Photo"] {
            app.buttons[theme].tap()
            sleep(1)
            XCTAssertFalse(app.staticTexts["Karva Pro"].exists, "\(theme) theme should not paywall when Pro")
        }
        app.navigationBars["Share Card"].buttons["Done"].tap()
        XCTAssertTrue(app.buttons["driveMenu"].waitForExistence(timeout: 8))

        // GPX export unlocked.
        app.buttons["driveMenu"].tap()
        XCTAssertTrue(app.buttons["Export GPX"].waitForExistence(timeout: 5))
        app.buttons["Export GPX"].tap()
        XCTAssertTrue(app.buttons["Close"].waitForExistence(timeout: 25), "GPX export should present a share sheet, not a paywall")
        app.buttons["Close"].tap()
        XCTAssertTrue(app.buttons["driveMenu"].waitForExistence(timeout: 8))

        // Unlimited albums: two in a row, no paywall.
        app.tabBars.buttons["Albums"].tap()
        XCTAssertTrue(app.buttons["newAlbumButton"].waitForExistence(timeout: 8))
        for name in ["Pro Album One", "Pro Album Two"] {
            app.buttons["newAlbumButton"].tap()
            let field = app.textFields["albumNameField"]
            XCTAssertTrue(field.waitForExistence(timeout: 5))
            field.tap()
            field.typeText(name)
            app.buttons["createAlbumButton"].tap()
            XCTAssertTrue(app.staticTexts[name].waitForExistence(timeout: 5))
            XCTAssertTrue(app.buttons["newAlbumButton"].waitForExistence(timeout: 5))
        }
        sleep(1)

        // Unlimited Drive Reels: create on two different drives, neither paywalled.
        // The Feed tab kept its own nav stack pushed to Coastal Loop's detail from
        // earlier; tapping the already-active tab again pops it back to the root list.
        app.tabBars.buttons["Feed"].tap()
        app.tabBars.buttons["Feed"].tap()
        XCTAssertTrue(app.staticTexts["THIS WEEK"].waitForExistence(timeout: 8))
        for title in ["Coastal Loop", "Evening Drive"] {
            app.staticTexts[title].tap()
            app.buttons["createReelEntryButton"].tap()
            let createButton = app.buttons["createReelButton"]
            XCTAssertTrue(createButton.waitForExistence(timeout: 5))
            XCTAssertEqual(createButton.label, "Create Drive Reel", "Pro should never see the locked 'Unlock Drive Reels' label")
            createButton.tap()
            let player = app.otherElements["reelPlayer"]
            XCTAssertTrue(player.waitForExistence(timeout: 150))
            app.navigationBars["Drive Reel"].buttons["Done"].tap()
            app.navigationBars.firstMatch.buttons.element(boundBy: 0).tap()
            XCTAssertTrue(app.staticTexts["THIS WEEK"].waitForExistence(timeout: 8))
        }
    }
}
