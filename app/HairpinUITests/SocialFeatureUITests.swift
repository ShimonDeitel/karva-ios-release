import XCTest

/// Exercises the newest features: album-level photo merging, Album Reel
/// generation, the Leaderboard's signed-out join prompt, and the Instagram
/// Stories button's graceful absence (no Facebook App ID configured yet).
final class SocialFeatureUITests: XCTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testJAlbumWithDirectAndDrivePhotosPlusReel() throws {
        let app = XCUIApplication()
        // -forcePro: this exercises the Reel *rendering* pipeline, which is
        // covered separately from the free-credit gating logic (see
        // ProofUITests.testDDriveReelFreeThenPaywall and FullFeatureUITests.
        // testIProGatedFeaturesUnlocked). Without it, `hasUsedFreeReel` — an
        // @AppStorage flag that (correctly) persists across -uitest launches
        // on the same simulator, unlike the in-memory SwiftData store — would
        // already be spent from earlier test runs today, and tapping the
        // start button would correctly show the Pro paywall instead of
        // rendering, which is exactly what happened before this fix.
        app.launchArguments = ["-skipOnboarding", "-demoData", "-uitest", "-forcePro"]
        app.launch()
        XCTAssertTrue(app.staticTexts["THIS WEEK"].waitForExistence(timeout: 8))

        app.tabBars.buttons["Albums"].tap()
        XCTAssertTrue(app.staticTexts["Pacific Coast Album"].waitForExistence(timeout: 8))
        app.staticTexts["Pacific Coast Album"].tap()
        XCTAssertTrue(app.navigationBars["Pacific Coast Album"].waitForExistence(timeout: 8))

        // Direct album photo + drive photos should all be visible together.
        let thumbs = app.descendants(matching: .any).matching(identifier: "albumPhotoThumb")
        XCTAssertTrue(thumbs.firstMatch.waitForExistence(timeout: 8))
        XCTAssertGreaterThanOrEqual(thumbs.count, 3, "Direct photo + 2 Coastal Loop drive photos should all appear")

        // Album Reel generation.
        XCTAssertTrue(app.buttons["createAlbumReelButton"].waitForExistence(timeout: 5))
        app.buttons["createAlbumReelButton"].tap()
        XCTAssertTrue(app.navigationBars["Album Reel"].waitForExistence(timeout: 8), "Reel sheet should be fully presented before interacting with it")
        XCTAssertTrue(app.buttons["createAlbumReelStartButton"].waitForExistence(timeout: 5))
        app.buttons["createAlbumReelStartButton"].tap()

        let player = app.otherElements["albumReelPlayer"]
        XCTAssertTrue(player.waitForExistence(timeout: 220), "Album Reel should finish rendering")
    }

    @MainActor
    func testKLeaderboardShowsJoinPromptWhenSignedOut() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-skipOnboarding", "-demoData", "-uitest"]
        app.launch()
        XCTAssertTrue(app.staticTexts["THIS WEEK"].waitForExistence(timeout: 8))

        app.tabBars.buttons["Leaderboard"].tap()
        XCTAssertTrue(app.staticTexts["Who drives the most?"].waitForExistence(timeout: 8))
        let joinPromptCopy = app.staticTexts.matching(
            NSPredicate(format: "label BEGINSWITH 'Sign in to join the leaderboard and Community feed'")
        ).firstMatch
        XCTAssertTrue(joinPromptCopy.exists)
    }

    @MainActor
    func testLInstagramStoriesButtonAbsentWithoutAppID() throws {
        // No Facebook App ID is configured yet, so the direct Stories button
        // must stay hidden and the app must fall back to the plain share sheet.
        let app = XCUIApplication()
        app.launchArguments = ["-skipOnboarding", "-demoData", "-uitest"]
        app.launch()
        XCTAssertTrue(app.staticTexts["Coastal Loop"].waitForExistence(timeout: 8))
        app.staticTexts["Coastal Loop"].tap()

        app.buttons["shareCardButton"].tap()
        XCTAssertTrue(app.navigationBars["Share Card"].waitForExistence(timeout: 8))
        XCTAssertFalse(app.buttons["Share to Instagram Stories"].exists)
        XCTAssertTrue(app.staticTexts["Share"].exists, "Standard share button must still work as the fallback")
    }
}
