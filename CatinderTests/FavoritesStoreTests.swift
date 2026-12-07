import XCTest
@testable import Catinder

/// T3: favorites persisted as a JSON file (R-7, R-8, R-15) and reset in the composition root.
/// Every test uses its own temporary directory, never the app's real data.
///
/// All tests are `async` on purpose (R-22): with `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor`,
/// releasing any of the app's classes inside a *synchronous* XCTest method crashes the test host
/// in the Swift runtime (`swift_task_deinitOnExecutor` → "pointer being freed was not allocated").
/// The same release in the running app, or in an `async` test, works (verified locally).
@MainActor
final class FavoritesStoreTests: XCTestCase {
    private var directory: URL!
    private var fileURL: URL { directory.appendingPathComponent("Favorites.json") }

    override func setUp() async throws {
        directory = FileManager.default.temporaryDirectory.appendingPathComponent("FavoritesStoreTests-\(UUID().uuidString)")
    }

    override func tearDown() async throws {
        try? FileManager.default.removeItem(at: directory)
    }

    /// A second instance on the same file simulates an app relaunch.
    private func relaunchedStore() -> FavoritesStore {
        FavoritesStore(fileURL: fileURL)
    }

    // MARK: - Behaviour

    func testNewStoreIsEmpty() async {
        XCTAssertEqual(FavoritesStore(fileURL: fileURL).cats, [])
    }

    func testAddKeepsInsertionOrderAndIsIdempotent() async {
        let store = FavoritesStore(fileURL: fileURL)
        XCTAssertTrue(store.add(.milo))
        XCTAssertTrue(store.add(.luna))
        XCTAssertFalse(store.add(.milo), "saving an already saved cat changes nothing")
        XCTAssertEqual(store.cats.map(\.id), ["milo", "luna"])
        XCTAssertTrue(store.contains(id: "milo"))
        XCTAssertFalse(store.contains(id: "leo"))
    }

    func testRemoveThenAddAppendsAtTheEnd() async {
        let store = FavoritesStore(fileURL: fileURL)
        store.add(.milo)
        store.add(.luna)
        store.add(.leo)
        store.remove(id: "milo")
        XCTAssertEqual(store.cats.map(\.id), ["luna", "leo"])
        store.add(.milo)
        XCTAssertEqual(store.cats.map(\.id), ["luna", "leo", "milo"])
    }

    func testRemovingAMissingCatIsHarmless() async {
        let store = FavoritesStore(fileURL: fileURL)
        store.add(.milo)
        store.remove(id: "leo")
        XCTAssertEqual(store.cats.map(\.id), ["milo"])
    }

    // MARK: - Persistence

    func testChangesSurviveARelaunchImmediately() async {
        let store = FavoritesStore(fileURL: fileURL)
        store.add(.milo)
        store.add(.luna)
        XCTAssertEqual(relaunchedStore().cats, [.milo, .luna], "written on every change, full cat data")

        store.remove(id: "milo")
        XCTAssertEqual(relaunchedStore().cats, [.luna], "a removed cat stays removed")
    }

    func testFileFormatIsAVersionedEnvelope() async throws {
        let store = FavoritesStore(fileURL: fileURL)
        store.add(.luna)

        let object = try JSONSerialization.jsonObject(with: Data(contentsOf: fileURL)) as? [String: Any]
        XCTAssertEqual(object?["version"] as? Int, 1)
        let cats = object?["cats"] as? [[String: Any]]
        XCTAssertEqual(cats?.count, 1)
        XCTAssertEqual(cats?.first?["id"] as? String, "luna")
        XCTAssertEqual(cats?.first?["breedName"] as? String, "Siamese")
        XCTAssertEqual(cats?.first?["imageName"] as? String, "cat.fill")
    }

    func testCorruptFileReadsAsEmpty() async throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try Data("not json".utf8).write(to: fileURL)
        XCTAssertEqual(FavoritesStore(fileURL: fileURL).cats, [])
    }

    func testUnknownVersionReadsAsEmpty() async throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try Data(#"{"version":99,"cats":[]}"#.utf8).write(to: fileURL)
        XCTAssertEqual(FavoritesStore(fileURL: fileURL).cats, [])
    }

    func testRemoveAllClearsMemoryAndDisk() async {
        let store = FavoritesStore(fileURL: fileURL)
        store.add(.milo)
        store.removeAll()
        XCTAssertEqual(store.cats, [])
        XCTAssertEqual(relaunchedStore().cats, [])
    }

    // MARK: - Reset in the composition root

    func testResetClearsFavoritesBeforeFirstScreen() async {
        FavoritesStore(fileURL: fileURL).add(.milo)
        let configuration = LaunchConfiguration(environment: ["CATINDER_SCENARIO": "success", "CATINDER_RESET": "1"])
        let store = AppComposition.makeFavoritesStore(configuration: configuration, fileURL: fileURL)
        XCTAssertEqual(store.cats, [])
        XCTAssertEqual(relaunchedStore().cats, [], "reset is persisted")
    }

    func testLaunchWithoutResetKeepsFavorites() async {
        FavoritesStore(fileURL: fileURL).add(.milo)
        for environment in [["CATINDER_SCENARIO": "success"], ["CATINDER_RESET": "0"], [:]] {
            let store = AppComposition.makeFavoritesStore(configuration: LaunchConfiguration(environment: environment), fileURL: fileURL)
            XCTAssertEqual(store.cats.map(\.id), ["milo"], "no reset for \(environment)")
        }
    }
}
