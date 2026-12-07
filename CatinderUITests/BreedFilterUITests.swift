import XCTest

/// T6 (bonus): breed filter controls, filtered cycles, persistence/reset, and favorites.
final class BreedFilterUITests: XCTestCase {
    private typealias Launcher = CatinderUITestLauncher

    override func setUp() {
        continueAfterFailure = false
    }

    // MARK: - Helpers

    private func selection(in app: XCUIApplication) -> XCUIElement {
        app.staticTexts["breed.selection"]
    }

    private func waitForCat(_ id: String, in app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(Launcher.waitForValue(app.staticTexts["cat.name"], id), "expected \(id) on discovery", file: file, line: line)
    }

    /// Waits until the request started by the last tap has finished (next is shown again).
    private func waitForRequestToFinish(in app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(app.buttons["cat.next"].waitForExistence(timeout: Launcher.timeout), "request did not finish", file: file, line: line)
    }

    private func select(_ key: String, in app: XCUIApplication, expecting catID: String,
                        file: StaticString = #filePath, line: UInt = #line) {
        app.buttons["breed.\(key)"].tap()
        XCTAssertEqual(selection(in: app).value as? String, key, "breed.selection after tapping breed.\(key)", file: file, line: line)
        waitForRequestToFinish(in: app, file: file, line: line)
        waitForCat(catID, in: app, file: file, line: line)
    }

    private func next(to id: String, in app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line) {
        app.buttons["cat.next"].tap()
        waitForRequestToFinish(in: app, file: file, line: line)
        waitForCat(id, in: app, file: file, line: line)
    }

    // MARK: - Bonus: selection

    func testThreeControlsSelectAndExposeTheSelection() {
        let app = Launcher.launch(scenario: "success", reset: true)
        XCTAssertTrue(Launcher.waitForValue(selection(in: app), "all"), "breed.selection must start as all")
        for key in ["all", "tabby", "siamese"] {
            XCTAssertTrue(app.buttons["breed.\(key)"].isHittable, "breed.\(key) must be hittable")
        }
        waitForCat("milo", in: app)

        select("tabby", in: app, expecting: "milo")
        select("siamese", in: app, expecting: "luna")
        select("all", in: app, expecting: "luna")   // the unfiltered sequence continues: milo was first
        XCTAssertTrue(app.buttons["breed.all"].isSelected)
    }

    // MARK: - Bonus: filtered next

    func testTabbyCyclesMiloLeoMilo() {
        let app = Launcher.launch(scenario: "success", reset: true)
        waitForCat("milo", in: app)
        select("tabby", in: app, expecting: "milo")
        next(to: "leo", in: app)
        next(to: "milo", in: app)
    }

    func testSiameseCyclesLuna() {
        let app = Launcher.launch(scenario: "success", reset: true)
        waitForCat("milo", in: app)
        select("siamese", in: app, expecting: "luna")
        next(to: "luna", in: app)
    }

    // MARK: - Bonus: persistence

    func testFilterSurvivesRelaunchAndResetRestoresAll() {
        let app = Launcher.launch(scenario: "success", reset: true)
        waitForCat("milo", in: app)
        select("tabby", in: app, expecting: "milo")
        next(to: "leo", in: app)
        app.terminate()

        let relaunched = Launcher.launch(scenario: "success", reset: false)
        XCTAssertTrue(Launcher.waitForValue(selection(in: relaunched), "tabby"), "the filter must survive a relaunch")
        waitForCat("milo", in: relaunched)          // a new service starts each filter at its first result
        next(to: "leo", in: relaunched)             // ...and next keeps using the restored filter
        relaunched.terminate()

        let reset = Launcher.launch(scenario: "success", reset: true)
        XCTAssertTrue(Launcher.waitForValue(selection(in: reset), "all"), "reset restores all")
        waitForCat("milo", in: reset)
        next(to: "luna", in: reset)
    }

    // MARK: - Bonus: favorites

    func testSwitchingFiltersKeepsFavoritesAndAFilteredCatCanBeSavedAndRemoved() {
        let app = Launcher.launch(scenario: "success", reset: true)
        waitForCat("milo", in: app)
        app.buttons["cat.favorite"].tap()

        select("siamese", in: app, expecting: "luna")
        app.buttons["cat.favorite"].tap()           // a filtered cat can be saved
        select("tabby", in: app, expecting: "milo")
        select("all", in: app, expecting: "luna")

        app.buttons["nav.favorites"].tap()
        XCTAssertTrue(app.staticTexts["favorite.luna"].waitForExistence(timeout: Launcher.timeout), "favorite.luna missing")
        XCTAssertEqual(Launcher.favoriteIDsTopToBottom(in: app), ["milo", "luna"], "filters never remove favorites")

        app.buttons["favorite.remove.luna"].tap()   // ...and removed
        XCTAssertEqual(Launcher.favoriteIDsTopToBottom(in: app), ["milo"])

        app.buttons["nav.discovery"].tap()
        XCTAssertEqual(selection(in: app).value as? String, "all", "navigation keeps the selection")
    }

    // MARK: - Filter taps while a request is pending (R-12, R-19)

    func testFilterTapWhileLoadingUpdatesSelectionImmediately() {
        let app = Launcher.launch(scenario: "loading", reset: true)
        XCTAssertTrue(app.activityIndicators["cat.loading"].waitForExistence(timeout: Launcher.timeout), "cat.loading missing")
        XCTAssertTrue(app.buttons["breed.tabby"].isHittable, "filters stay available while loading (R-12)")

        app.buttons["breed.tabby"].tap()
        XCTAssertEqual(selection(in: app).value as? String, "tabby", "selection changes on tap (R-19)")
        XCTAssertTrue(app.activityIndicators["cat.loading"].exists, "a request for the new filter is pending")
        XCTAssertFalse(app.staticTexts["cat.error"].exists, "the cancelled request must not show an error")
        XCTAssertFalse(app.buttons["cat.next"].isHittable)
        XCTAssertTrue(app.buttons["nav.favorites"].isHittable)
    }
}
