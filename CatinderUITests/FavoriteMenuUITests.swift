import XCTest

/// R-27: a long press on a saved `cat.favorite` offers "Remove from Favorites";
/// a plain tap stays an idempotent save.
final class FavoriteMenuUITests: XCTestCase {
    private typealias Launcher = CatinderUITestLauncher
    private var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
        app = Launcher.launch(scenario: "success", reset: true)
        XCTAssertTrue(Launcher.waitForValue(app.staticTexts["cat.name"], "milo"), "first cat must be milo")
    }

    private var favoriteButton: XCUIElement { app.buttons["cat.favorite"] }
    private var removeMenuItem: XCUIElement { app.buttons["Remove from Favorites"] }

    func testLongPressOnSavedCatRemovesItAndResetsTheButton() {
        favoriteButton.tap()
        XCTAssertEqual(favoriteButton.label, "Saved")

        favoriteButton.press(forDuration: 1.0)
        XCTAssertTrue(removeMenuItem.waitForExistence(timeout: Launcher.timeout), "long press must offer Remove from Favorites")
        removeMenuItem.tap()

        XCTAssertEqual(favoriteButton.label, "Favorite", "the button returns to its unsaved look")
        XCTAssertTrue(favoriteButton.isHittable)
        app.buttons["nav.favorites"].tap()
        XCTAssertTrue(app.staticTexts["favorites.empty"].waitForExistence(timeout: Launcher.timeout), "the cat must be removed")
    }

    func testTapsNeverOpenTheMenuOrRemove() {
        favoriteButton.tap()
        favoriteButton.tap()
        XCTAssertFalse(removeMenuItem.exists, "a tap must not open the menu")
        XCTAssertEqual(favoriteButton.label, "Saved", "a second tap keeps the cat saved (idempotent)")

        app.buttons["nav.favorites"].tap()
        XCTAssertTrue(app.staticTexts["favorite.milo"].waitForExistence(timeout: Launcher.timeout), "favorite.milo missing")
        XCTAssertEqual(app.staticTexts.matching(identifier: "favorite.milo").count, 1)
    }

    func testLongPressOnUnsavedCatOffersNoRemoval() {
        // Without a menu, UIKit treats a long press like a tap (it saves); only the absence of
        // the removal menu is asserted here.
        favoriteButton.press(forDuration: 1.0)
        XCTAssertFalse(removeMenuItem.waitForExistence(timeout: 2), "nothing to remove before saving")
    }
}
