import Foundation

/// What the launch environment asks for (see TASKS_AND_GRADES.md, "How the grader runs the app").
/// A pure value: parsing is unit-tested without launching the app.
struct LaunchConfiguration: Equatable {
    enum Scenario: Equatable {
        case success
        case loading
        case failFirst
        /// No `CATINDER_SCENARIO`, or a value that is not one of the three published ones.
        /// The app still runs fully offline on the fixture.
        case unspecified
    }

    static let scenarioKey = "CATINDER_SCENARIO"
    static let resetKey = "CATINDER_RESET"

    let scenario: Scenario
    /// `true` only for `CATINDER_RESET=1`: clear persisted state before the first screen.
    let shouldReset: Bool

    init(environment: [String: String]) {
        switch environment[Self.scenarioKey] {
        case "success": scenario = .success
        case "loading": scenario = .loading
        case "fail-first": scenario = .failFirst
        default: scenario = .unspecified
        }
        shouldReset = environment[Self.resetKey] == "1"
    }

    var serviceFailsFirst: Bool { scenario == .failFirst }

    /// Returns a **new** fixture service on every call: `failFirst` only for `fail-first`.
    /// The `loading` delay is applied by the fixture itself from the process environment.
    func makeCatService() -> any CatService {
        FixtureCatService(failFirst: serviceFailsFirst)
    }
}
