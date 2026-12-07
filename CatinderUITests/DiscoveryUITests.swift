import XCTest

/// T2: discovery loading, success, failure/retry, next cycle, and no new request on tab return.
final class DiscoveryUITests: XCTestCase {
    private typealias Launcher = CatinderUITestLauncher

    override func setUp() {
        continueAfterFailure = false
    }

    func testLoadingStateHidesCatAndActions() {
        // `loading` keeps the first request pending for 30 s.
        let app = Launcher.launch(scenario: "loading", reset: true)
        XCTAssertTrue(app.activityIndicators["cat.loading"].waitForExistence(timeout: Launcher.timeout), "cat.loading missing")

        XCTAssertFalse(app.images["cat.image"].exists, "cat.image must be hidden while loading")
        XCTAssertFalse(app.staticTexts["cat.name"].exists, "cat.name must be hidden while loading")
        XCTAssertFalse(app.buttons["cat.next"].isHittable, "cat.next must not be hittable while loading")
        XCTAssertFalse(app.buttons["cat.favorite"].isHittable, "cat.favorite must not be hittable while loading")
        XCTAssertFalse(app.buttons["cat.retry"].isHittable, "cat.retry must not be hittable while loading")
        XCTAssertTrue(app.buttons["nav.favorites"].isHittable, "navigation must stay available")
    }

    func testFirstCatIsMiloWithImage() {
        let app = Launcher.launch(scenario: "success", reset: true)
        XCTAssertTrue(Launcher.waitForValue(app.staticTexts["cat.name"], "milo"), "first cat must be milo")
        XCTAssertTrue(app.images["cat.image"].exists, "cat.image missing after success")
        XCTAssertFalse(app.activityIndicators["cat.loading"].exists)
        XCTAssertTrue(app.buttons["cat.next"].isHittable)
        XCTAssertTrue(app.buttons["cat.favorite"].isHittable)
        XCTAssertFalse(app.staticTexts["cat.error"].exists)
    }

    func testNextCyclesLunaLeoMilo() {
        let app = Launcher.launch(scenario: "success", reset: true)
        let name = app.staticTexts["cat.name"]
        XCTAssertTrue(Launcher.waitForValue(name, "milo"), "first cat must be milo")

        for expected in ["luna", "leo", "milo"] {
            app.buttons["cat.next"].tap()
            XCTAssertTrue(Launcher.waitForValue(name, expected), "expected \(expected) after next")
        }
    }

    func testFailFirstShowsErrorAndRetryReturnsMilo() {
        let app = Launcher.launch(scenario: "fail-first", reset: true)
        XCTAssertTrue(app.staticTexts["cat.error"].waitForExistence(timeout: Launcher.timeout), "cat.error missing")
        let retry = app.buttons["cat.retry"]
        XCTAssertTrue(retry.isHittable, "retry must be available after failure")
        XCTAssertFalse(app.staticTexts["cat.name"].exists)
        XCTAssertFalse(app.buttons["cat.favorite"].isHittable, "nothing to save in the error state")

        retry.tap()
        XCTAssertTrue(Launcher.waitForValue(app.staticTexts["cat.name"], "milo"), "retry must return milo from the same service")
        XCTAssertFalse(app.staticTexts["cat.error"].exists)
    }

    func testReturningToDiscoveryDoesNotStartAnotherRequest() {
        let app = Launcher.launch(scenario: "success", reset: true)
        let name = app.staticTexts["cat.name"]
        XCTAssertTrue(Launcher.waitForValue(name, "milo"), "first cat must be milo")

        app.buttons["nav.favorites"].tap()
        app.buttons["nav.discovery"].tap()

        XCTAssertFalse(app.activityIndicators["cat.loading"].exists, "returning must not start a request")
        Thread.sleep(forTimeInterval: 1.5)   // longer than one fixture request
        XCTAssertEqual(name.value as? String, "milo", "the displayed cat must not change")
    }
}
