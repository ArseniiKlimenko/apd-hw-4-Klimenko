import XCTest

/// T1: navigation controls exist, are hittable, and discovery is initially selected.
final class NavigationUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    func testDiscoveryIsInitiallySelectedAndBothTabsAreHittable() {
        let app = CatinderUITestLauncher.launch(scenario: "success", reset: true)
        let discovery = app.buttons["nav.discovery"]
        let favorites = app.buttons["nav.favorites"]

        XCTAssertTrue(discovery.waitForExistence(timeout: CatinderUITestLauncher.timeout), "nav.discovery missing")
        XCTAssertTrue(favorites.exists, "nav.favorites missing")
        XCTAssertTrue(discovery.isHittable)
        XCTAssertTrue(favorites.isHittable)
        XCTAssertTrue(discovery.isSelected, "discovery must be selected on launch")
        XCTAssertFalse(favorites.isSelected)
    }

    func testSwitchingTabsMovesSelection() {
        let app = CatinderUITestLauncher.launch(scenario: "success", reset: true)
        let discovery = app.buttons["nav.discovery"]
        let favorites = app.buttons["nav.favorites"]
        XCTAssertTrue(favorites.waitForExistence(timeout: CatinderUITestLauncher.timeout), "nav.favorites missing")

        favorites.tap()
        XCTAssertTrue(favorites.isSelected)
        XCTAssertFalse(discovery.isSelected)

        discovery.tap()
        XCTAssertTrue(discovery.isSelected)
        XCTAssertFalse(favorites.isSelected)
    }

    func testNavigationStaysAvailableWhileRequestIsPending() {
        // In the `loading` scenario the first request takes 30 s, so it is still pending here.
        let app = CatinderUITestLauncher.launch(scenario: "loading", reset: true)
        let discovery = app.buttons["nav.discovery"]
        let favorites = app.buttons["nav.favorites"]
        XCTAssertTrue(favorites.waitForExistence(timeout: CatinderUITestLauncher.timeout), "nav.favorites missing")
        XCTAssertTrue(favorites.isHittable, "navigation must stay hittable while loading")

        favorites.tap()
        XCTAssertTrue(favorites.isSelected)
        XCTAssertTrue(discovery.isHittable)
        discovery.tap()
        XCTAssertTrue(discovery.isSelected)
    }
}
