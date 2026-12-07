import XCTest

/// Launch helper shared by this project's UI tests.
/// Names are prefixed with `Catinder` to avoid clashing with symbols in grader-owned test files
/// compiled into the same target.
enum CatinderUITestLauncher {
    /// Launches a fresh app process.
    /// - Parameters:
    ///   - scenario: value for `CATINDER_SCENARIO`, or `nil` to launch without one.
    ///   - reset: when `true`, passes `CATINDER_RESET=1` (use only on the first launch of a scenario).
    @discardableResult
    static func launch(scenario: String? = "success", reset: Bool = true) -> XCUIApplication {
        let app = XCUIApplication()
        if let scenario { app.launchEnvironment["CATINDER_SCENARIO"] = scenario }
        if reset { app.launchEnvironment["CATINDER_RESET"] = "1" }
        app.launch()
        return app
    }

    static let timeout: TimeInterval = 10

    /// Values (cat IDs) of the visible `favorite.<id>` elements, top to bottom.
    static func favoriteIDsTopToBottom(in app: XCUIApplication) -> [String] {
        let rows = app.staticTexts.matching(NSPredicate(format: "identifier BEGINSWITH 'favorite.'")).allElementsBoundByIndex
        return rows.sorted { $0.frame.minY < $1.frame.minY }.compactMap { $0.value as? String }
    }

    /// Waits until `element` exists and its accessibility value equals `value`.
    @discardableResult
    static func waitForValue(_ element: XCUIElement, _ value: String, timeout: TimeInterval = timeout) -> Bool {
        let predicate = NSPredicate(format: "exists == true AND value == %@", value)
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: element)
        return XCTWaiter.wait(for: [expectation], timeout: timeout) == .completed
    }
}
