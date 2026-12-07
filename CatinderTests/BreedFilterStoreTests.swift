import XCTest
@testable import Catinder

/// T6 (bonus): the selected breed filter is persisted (R-16) and reset restores `all`.
/// All tests are `async` (R-22).
@MainActor
final class BreedFilterStoreTests: XCTestCase {
    private var directory: URL!
    private var fileURL: URL { directory.appendingPathComponent("BreedFilter.json") }

    override func setUp() async throws {
        directory = FileManager.default.temporaryDirectory.appendingPathComponent("BreedFilterStoreTests-\(UUID().uuidString)")
    }

    override func tearDown() async throws {
        try? FileManager.default.removeItem(at: directory)
    }

    func testFilterKeysAndBreedIDsMatchTheContract() async {
        XCTAssertEqual(BreedFilter.allCases.map(\.rawValue), ["all", "tabby", "siamese"])
        XCTAssertEqual(BreedFilter.allCases.map(\.breedID), [nil, "tabby", "siamese"])
    }

    func testDefaultIsAll() async {
        XCTAssertEqual(BreedFilterStore(fileURL: fileURL).selection, .all)
    }

    func testSelectionSurvivesARelaunch() async {
        BreedFilterStore(fileURL: fileURL).select(.siamese)
        XCTAssertEqual(BreedFilterStore(fileURL: fileURL).selection, .siamese)
    }

    func testCorruptFileReadsAsAll() async throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try Data(#"{"version":1,"selection":"lion"}"#.utf8).write(to: fileURL)
        XCTAssertEqual(BreedFilterStore(fileURL: fileURL).selection, .all)
    }

    func testResetInTheCompositionRootRestoresAll() async {
        BreedFilterStore(fileURL: fileURL).select(.tabby)
        let reset = LaunchConfiguration(environment: ["CATINDER_RESET": "1"])
        XCTAssertEqual(AppComposition.makeBreedFilterStore(configuration: reset, fileURL: fileURL).selection, .all)
        XCTAssertEqual(BreedFilterStore(fileURL: fileURL).selection, .all, "reset is persisted")
    }

    func testLaunchWithoutResetKeepsTheFilter() async {
        BreedFilterStore(fileURL: fileURL).select(.tabby)
        let plain = LaunchConfiguration(environment: ["CATINDER_SCENARIO": "success"])
        XCTAssertEqual(AppComposition.makeBreedFilterStore(configuration: plain, fileURL: fileURL).selection, .tabby)
    }
}
