import XCTest

/// End-to-end proof flows. Not part of the regular suite mindset: these drive
/// the whole app (record a simulated drive, tour every screen) and attach
/// screenshots for review. Run with simctl location simulating movement.
final class ProofUITests: XCTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testARecordSimulatedDrive() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-skipOnboarding", "-uitest"]
        app.launch()

        app.tabBars.buttons["Record"].tap()
        let go = app.buttons["Start recording"]
        XCTAssertTrue(go.waitForExistence(timeout: 5))
        go.tap()

        // If the permission alert appears (not pre-granted), allow and retap.
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let allow = springboard.buttons.matching(
            NSPredicate(format: "label CONTAINS 'While Using'")).firstMatch
        if allow.waitForExistence(timeout: 4) {
            allow.tap()
            if go.waitForExistence(timeout: 3) { go.tap() }
        }

        let stop = app.buttons["Stop recording"]
        XCTAssertTrue(stop.waitForExistence(timeout: 8))

        // Drive: simctl location is moving the device along a route.
        sleep(50)
        attach(app, "a1-recording-live")
        sleep(40)
        attach(app, "a2-recording-later")

        stop.tap()
        let save = app.buttons["Save Drive"]
        XCTAssertTrue(save.waitForExistence(timeout: 5))
        save.tap()

        XCTAssertTrue(app.staticTexts["Drive Saved"].waitForExistence(timeout: 10))
        sleep(3)
        attach(app, "a3-drive-saved")

        app.buttons["shareCardButton"].tap()
        XCTAssertTrue(app.navigationBars["Share Card"].waitForExistence(timeout: 8))
        sleep(4)
        attach(app, "a4-share-card")
    }

    @MainActor
    func testBScreensTour() throws {
        let app = XCUIApplication()
        // -forcePro: -demoData now seeds a "Pacific Coast Album", so a free-tier
        // launch no longer has zero albums — without this, the app correctly
        // shows the Pro paywall (existing "first album free" rule) instead of
        // the new-album sheet this tour walks through.
        app.launchArguments = ["-skipOnboarding", "-demoData", "-uitest", "-forcePro"]
        app.launch()

        XCTAssertTrue(app.staticTexts["THIS WEEK"].waitForExistence(timeout: 8))
        sleep(4)
        attach(app, "b1-feed")

        app.staticTexts["Coastal Loop"].tap()
        XCTAssertTrue(app.staticTexts["Carmel Highlands to Big Sur"].waitForExistence(timeout: 8))
        sleep(3)
        attach(app, "b2-drive-detail")

        app.buttons["shareCardButton"].tap()
        XCTAssertTrue(app.navigationBars["Share Card"].waitForExistence(timeout: 8))
        sleep(4)
        attach(app, "b3-share-blaze")

        app.buttons["Paper"].tap()
        sleep(2)
        attach(app, "b4-share-paper")

        app.buttons["9:16"].tap()
        sleep(2)
        attach(app, "b5-share-story")

        app.navigationBars["Share Card"].buttons["Done"].tap()

        app.tabBars.buttons["Albums"].tap()
        let newAlbum = app.buttons["newAlbumButton"]
        XCTAssertTrue(newAlbum.waitForExistence(timeout: 5))
        newAlbum.tap()
        let field = app.textFields["albumNameField"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()
        field.typeText("West Coast Trip")
        app.buttons["createAlbumButton"].tap()
        sleep(2)
        attach(app, "b6-albums")

        app.tabBars.buttons["You"].tap()
        XCTAssertTrue(app.staticTexts["ALL TIME"].waitForExistence(timeout: 5))
        sleep(1)
        attach(app, "b7-you")

        app.buttons["youSettingsButton"].tap()
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 5))
        sleep(1)
        attach(app, "b8-settings")

        let upgrade = app.buttons["Upgrade to Pro"]
        if upgrade.waitForExistence(timeout: 3) {
            upgrade.tap()
            sleep(3)
            attach(app, "b9-paywall")
        }
    }

    @MainActor
    func testCOnboarding() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-resetOnboarding", "-uitest"]
        app.launch()

        XCTAssertTrue(app.staticTexts["KARVA"].waitForExistence(timeout: 8))
        sleep(3)
        attach(app, "c1-onboarding")

        app.buttons["Get Started"].tap()
        sleep(1)
        attach(app, "c2-onboarding-steps")
    }

    @MainActor
    func testDDriveReelFreeThenPaywall() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-skipOnboarding", "-demoData", "-uitest"]
        app.launch()

        XCTAssertTrue(app.staticTexts["Coastal Loop"].waitForExistence(timeout: 8))
        app.staticTexts["Coastal Loop"].tap()

        let reelEntry = app.buttons["createReelEntryButton"]
        XCTAssertTrue(reelEntry.waitForExistence(timeout: 8))
        reelEntry.tap()

        let createButton = app.buttons["createReelButton"]
        XCTAssertTrue(createButton.waitForExistence(timeout: 5))
        createButton.tap()

        let player = app.otherElements["reelPlayer"]
        XCTAssertTrue(player.waitForExistence(timeout: 150), "Reel should finish rendering within 150s")
        sleep(2)
        attach(app, "d1-reel-ready")

        app.navigationBars["Drive Reel"].buttons["Done"].tap()

        // Second drive: the free Reel is spent, so this should show the paywall instead.
        app.navigationBars.firstMatch.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(app.staticTexts["Evening Drive"].waitForExistence(timeout: 8))
        app.staticTexts["Evening Drive"].tap()

        let secondReelEntry = app.buttons["createReelEntryButton"]
        XCTAssertTrue(secondReelEntry.waitForExistence(timeout: 8))
        secondReelEntry.tap()

        let unlockButton = app.buttons["createReelButton"]
        XCTAssertTrue(unlockButton.waitForExistence(timeout: 5))
        XCTAssertEqual(unlockButton.label, "Unlock Drive Reels")
        unlockButton.tap()

        XCTAssertTrue(app.staticTexts["Karva Pro"].waitForExistence(timeout: 8))
        sleep(2)
        attach(app, "d2-reel-paywall")
    }

    private func attach(_ app: XCUIApplication, _ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }
}
