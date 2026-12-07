import XCTest

/// T4: saving from discovery, the favorites list (empty state, idempotency, order, remove)
/// and navigation that preserves both screens.
final class FavoritesUITests: XCTestCase {
    private typealias Launcher = CatinderUITestLauncher
    private var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
        app = Launcher.launch(scenario: "success", reset: true)
    }

    // MARK: - Helpers

    private var catName: XCUIElement { app.staticTexts["cat.name"] }

    private func waitForCat(_ id: String, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(Launcher.waitForValue(catName, id), "expected \(id) on discovery", file: file, line: line)
    }

    private func next(to id: String, file: StaticString = #filePath, line: UInt = #line) {
        app.buttons["cat.next"].tap()
        waitForCat(id, file: file, line: line)
    }

    private func saveCurrentCat() {
        app.buttons["cat.favorite"].tap()
    }

    private func openFavorites() {
        app.buttons["nav.favorites"].tap()
    }

    private func openDiscovery() {
        app.buttons["nav.discovery"].tap()
    }

    private func favorite(_ id: String) -> XCUIElement {
        app.staticTexts["favorite.\(id)"]
    }

    /// IDs of the visible favorites, top to bottom.
    private func favoriteIDsTopToBottom() -> [String] {
        let rows = app.staticTexts.matching(NSPredicate(format: "identifier BEGINSWITH 'favorite.'")).allElementsBoundByIndex
        return rows.sorted { $0.frame.minY < $1.frame.minY }.compactMap { $0.value as? String }
    }

    private func waitUntilGone(_ element: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        let gone = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: element)
        XCTAssertEqual(XCTWaiter.wait(for: [gone], timeout: Launcher.timeout), .completed, "\(element) should disappear", file: file, line: line)
    }

    // MARK: - Tests

    func testEmptyStateAfterReset() {
        openFavorites()
        XCTAssertTrue(app.staticTexts["favorites.empty"].waitForExistence(timeout: Launcher.timeout), "favorites.empty missing")
        XCTAssertEqual(favoriteIDsTopToBottom(), [])
    }

    func testSavedCatAppearsWithValueAndRemoveButton() {
        waitForCat("milo")
        saveCurrentCat()
        openFavorites()

        let milo = favorite("milo")
        XCTAssertTrue(milo.waitForExistence(timeout: Launcher.timeout), "favorite.milo missing")
        XCTAssertEqual(milo.value as? String, "milo")
        XCTAssertTrue(app.buttons["favorite.remove.milo"].isHittable, "favorite.remove.milo must be hittable")
        XCTAssertFalse(app.staticTexts["favorites.empty"].exists, "empty state must be hidden when a cat is saved")
    }

    func testSavingTwiceIsIdempotentAndShowsSaved() {
        waitForCat("milo")
        let favoriteButton = app.buttons["cat.favorite"]
        saveCurrentCat()
        XCTAssertTrue(favoriteButton.isHittable, "favorite stays available after saving (R-23)")
        XCTAssertEqual(favoriteButton.label, "Saved", "saved feedback (R-23)")
        saveCurrentCat()

        openFavorites()
        XCTAssertTrue(favorite("milo").waitForExistence(timeout: Launcher.timeout), "favorite.milo missing")
        XCTAssertEqual(app.staticTexts.matching(identifier: "favorite.milo").count, 1, "saving twice must not duplicate")
    }

    func testInsertionOrderRemoveAndReAddAppends() {
        waitForCat("milo")
        saveCurrentCat()
        next(to: "luna")
        saveCurrentCat()
        next(to: "leo")
        saveCurrentCat()

        openFavorites()
        XCTAssertTrue(favorite("leo").waitForExistence(timeout: Launcher.timeout), "favorite.leo missing")
        XCTAssertEqual(favoriteIDsTopToBottom(), ["milo", "luna", "leo"], "earliest at the top")

        app.buttons["favorite.remove.luna"].tap()
        waitUntilGone(favorite("luna"))
        XCTAssertEqual(favoriteIDsTopToBottom(), ["milo", "leo"])

        openDiscovery()
        waitForCat("leo")
        next(to: "milo")
        next(to: "luna")
        saveCurrentCat()

        openFavorites()
        XCTAssertTrue(favorite("luna").waitForExistence(timeout: Launcher.timeout), "re-added luna missing")
        XCTAssertEqual(favoriteIDsTopToBottom(), ["milo", "leo", "luna"], "re-adding appends at the end")
    }

    func testRemovingLastCatShowsEmptyStateAndResetsSavedFeedback() {
        waitForCat("milo")
        saveCurrentCat()
        openFavorites()
        app.buttons["favorite.remove.milo"].tap()
        waitUntilGone(favorite("milo"))
        XCTAssertTrue(app.staticTexts["favorites.empty"].exists, "empty state after removing the last cat")

        openDiscovery()
        XCTAssertEqual(app.buttons["cat.favorite"].label, "Favorite", "discovery reflects the removal")
    }

    func testSwitchingScreensKeepsDiscoveryAndFavorites() {
        waitForCat("milo")
        saveCurrentCat()
        next(to: "luna")

        openFavorites()
        XCTAssertTrue(favorite("milo").waitForExistence(timeout: Launcher.timeout), "favorite.milo missing")
        openDiscovery()
        XCTAssertFalse(app.activityIndicators["cat.loading"].exists, "returning must not start a request")
        XCTAssertEqual(catName.value as? String, "luna", "discovery keeps its cat")

        openFavorites()
        XCTAssertEqual(favoriteIDsTopToBottom(), ["milo"], "switching screens does not alter favorites")
    }
}
