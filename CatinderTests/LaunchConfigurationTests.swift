import XCTest
@testable import Catinder

/// T1: parsing of CATINDER_SCENARIO / CATINDER_RESET and the service each launch gets.
@MainActor
final class LaunchConfigurationTests: XCTestCase {
    func testScenarioParsing() {
        let cases: [(String?, LaunchConfiguration.Scenario, Bool)] = [
            ("success", .success, false),
            ("loading", .loading, false),
            ("fail-first", .failFirst, true),
            (nil, .unspecified, false),
            ("", .unspecified, false),
            ("FAIL-FIRST", .unspecified, false),   // exact values only
            ("something-else", .unspecified, false)
        ]
        for (raw, expectedScenario, expectedFailFirst) in cases {
            var environment: [String: String] = [:]
            if let raw { environment["CATINDER_SCENARIO"] = raw }
            let configuration = LaunchConfiguration(environment: environment)
            XCTAssertEqual(configuration.scenario, expectedScenario, "scenario for \(String(describing: raw))")
            XCTAssertEqual(configuration.serviceFailsFirst, expectedFailFirst, "failFirst for \(String(describing: raw))")
        }
    }

    func testResetOnlyWhenValueIsExactlyOne() {
        XCTAssertTrue(LaunchConfiguration(environment: ["CATINDER_RESET": "1"]).shouldReset)
        for value in [nil, "0", "", "true", "yes", " 1"] as [String?] {
            var environment: [String: String] = [:]
            if let value { environment["CATINDER_RESET"] = value }
            XCTAssertFalse(LaunchConfiguration(environment: environment).shouldReset, "reset for \(String(describing: value))")
        }
    }

    func testScenarioAndResetAreIndependent() {
        let configuration = LaunchConfiguration(environment: ["CATINDER_SCENARIO": "fail-first", "CATINDER_RESET": "1"])
        XCTAssertEqual(configuration.scenario, .failFirst)
        XCTAssertTrue(configuration.shouldReset)
    }

    // Integration with the real fixture (about 1 s per request).

    func testFailFirstServiceFailsOnceThenReturnsMilo() async throws {
        let service = LaunchConfiguration(environment: ["CATINDER_SCENARIO": "fail-first"]).makeCatService()
        do {
            _ = try await service.nextCat(breedID: nil)
            XCTFail("first request must fail in fail-first")
        } catch {
            // expected
        }
        let cat = try await service.nextCat(breedID: nil)
        XCTAssertEqual(cat.id, "milo")
    }

    func testEachCallCreatesANewServiceStartingAtMilo() async throws {
        let configuration = LaunchConfiguration(environment: ["CATINDER_SCENARIO": "success"])
        let first = try await configuration.makeCatService().nextCat(breedID: nil)
        let second = try await configuration.makeCatService().nextCat(breedID: nil)
        XCTAssertEqual([first.id, second.id], ["milo", "milo"])
    }
}
