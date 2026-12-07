import XCTest

/// T5: favorites survive real process relaunches (terminate + launch without CATINDER_RESET).
/// Every relaunch uses a new `XCUIApplication`, so nothing can survive in test-process memory.
final class PersistenceUITests: XCTestCase {
    private typealias Launcher = CatinderUITestLauncher

    override func setUp() {
        continueAfterFailure = false
    }

    // MARK: - Helpers

    private func waitForCat(_ id: String, in app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(Launcher.waitForValue(app.staticTexts["cat.name"], id), "expected \(id) on discovery", file: file, line: line)
    }

    private func saveCurrentCat(in app: XCUIApplication) {
        app.buttons["cat.favorite"].tap()
    }

    private func next(to id: String, in app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line) {
        app.buttons["cat.next"].tap()
        waitForCat(id, in: app, file: file, line: line)
    }

    /// Terminates `app` and launches a new process **without** `CATINDER_RESET`.
    private func relaunch(_ app: XCUIApplication, scenario: String = "success") -> XCUIApplication {
        app.terminate()
        return Launcher.launch(scenario: scenario, reset: false)
    }

    /// Opens the favorites tab and waits until it shows either rows or the empty state.
    private func openFavorites(in app: XCUIApplication, expecting expectedIDs: [String],
                               file: StaticString = #filePath, line: UInt = #line) {
        app.buttons["nav.favorites"].tap()
        let marker = expectedIDs.last.map { app.staticTexts["favorite.\($0)"] } ?? app.staticTexts["favorites.empty"]
        XCTAssertTrue(marker.waitForExistence(timeout: Launcher.timeout), "favorites screen did not show \(expectedIDs)", file: file, line: line)
        XCTAssertEqual(Launcher.favoriteIDsTopToBottom(in: app), expectedIDs, file: file, line: line)
    }

    // MARK: - Tests

    func testSavedCatsSurviveRelaunchInOrder() {
        let app = Launcher.launch(scenario: "success", reset: true)
        waitForCat("milo", in: app)
        saveCurrentCat(in: app)
        next(to: "luna", in: app)
        saveCurrentCat(in: app)

        let relaunched = relaunch(app)
        openFavorites(in: relaunched, expecting: ["milo", "luna"])
        XCTAssertEqual(relaunched.staticTexts["favorite.milo"].value as? String, "milo")
        XCTAssertTrue(relaunched.buttons["favorite.remove.luna"].isHittable)
    }

    func testRemovedCatStaysRemovedAcrossTwoRelaunches() {
        let app = Launcher.launch(scenario: "success", reset: true)
        waitForCat("milo", in: app)
        saveCurrentCat(in: app)
        next(to: "luna", in: app)
        saveCurrentCat(in: app)

        openFavorites(in: app, expecting: ["milo", "luna"])
        app.buttons["favorite.remove.milo"].tap()
        XCTAssertEqual(Launcher.favoriteIDsTopToBottom(in: app), ["luna"])

        let second = relaunch(app)
        openFavorites(in: second, expecting: ["luna"])

        let third = relaunch(second)
        openFavorites(in: third, expecting: ["luna"])
        XCTAssertFalse(third.staticTexts["favorite.milo"].exists, "a removed cat must stay removed")
    }

    func testResetOnALaterLaunchClearsFavorites() {
        let app = Launcher.launch(scenario: "success", reset: true)
        waitForCat("milo", in: app)
        saveCurrentCat(in: app)
        app.terminate()

        let reset = Launcher.launch(scenario: "success", reset: true)
        openFavorites(in: reset, expecting: [])

        // The grader passes the reset flag only on the first launch of a scenario,
        // so the cleared state must also be on disk for the next launch without it.
        let afterReset = relaunch(reset)
        openFavorites(in: afterReset, expecting: [])
    }

    /// Checks the feedback in both directions, so stale data on disk cannot make it pass by accident.
    func testSavedFeedbackFollowsDiskAcrossRelaunches() {
        let app = Launcher.launch(scenario: "success", reset: true)
        waitForCat("milo", in: app)
        XCTAssertEqual(app.buttons["cat.favorite"].label, "Favorite", "nothing saved after reset")
        saveCurrentCat(in: app)

        let second = relaunch(app)
        waitForCat("milo", in: second)
        XCTAssertEqual(second.buttons["cat.favorite"].label, "Saved", "saved state is read from disk (R-23)")

        openFavorites(in: second, expecting: ["milo"])
        second.buttons["favorite.remove.milo"].tap()

        let third = relaunch(second)
        waitForCat("milo", in: third)
        XCTAssertEqual(third.buttons["cat.favorite"].label, "Favorite", "the removal is read from disk too")
    }

    func testRelaunchInAnotherScenarioKeepsFavorites() {
        let app = Launcher.launch(scenario: "success", reset: true)
        waitForCat("milo", in: app)
        saveCurrentCat(in: app)

        let failFirst = relaunch(app, scenario: "fail-first")
        XCTAssertTrue(failFirst.staticTexts["cat.error"].waitForExistence(timeout: Launcher.timeout), "fail-first error expected")
        openFavorites(in: failFirst, expecting: ["milo"])
    }
}
