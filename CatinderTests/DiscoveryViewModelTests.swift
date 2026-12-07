import XCTest
@testable import Catinder

/// T2: discovery state machine and the one-request-in-flight rule.
/// T4: saving the displayed cat. T6: breed filter. All tests are `async` (R-22).
@MainActor
final class DiscoveryViewModelTests: XCTestCase {
    private var service: ControlledCatService!
    private var store: FavoritesStore!
    private var breedStore: BreedFilterStore!
    private var viewModel: DiscoveryViewModel!
    private var observedStates: [DiscoveryViewModel.State] = []
    private var directory: URL!

    override func setUp() async throws {
        directory = FileManager.default.temporaryDirectory.appendingPathComponent("DiscoveryViewModelTests-\(UUID().uuidString)")
        service = ControlledCatService()
        store = FavoritesStore(fileURL: directory.appendingPathComponent("Favorites.json"))
        breedStore = BreedFilterStore(fileURL: directory.appendingPathComponent("BreedFilter.json"))
        viewModel = DiscoveryViewModel(service: service, favoritesStore: store, breedFilterStore: breedStore)
        observedStates = []
        viewModel.onStateChange = { [unowned self] in observedStates.append($0) }
    }

    override func tearDown() async throws {
        // Released here, inside an async context (R-22).
        viewModel = nil
        store = nil
        breedStore = nil
        service = nil
        try? FileManager.default.removeItem(at: directory)
    }

    private func loadMilo() async {
        viewModel.start()
        await service.waitForRequests(1)
        await finish { service.succeed(.milo) }
    }

    /// Resolves the in-flight request and waits until the view model has handled it.
    private func finish(_ resolve: () -> Void) async {
        let task = viewModel.currentTask
        XCTAssertNotNil(task, "a request should be in flight")
        resolve()
        await task?.value
    }

    func testInitialStateIsLoadingAndNothingIsRequestedBeforeStart() async {
        XCTAssertEqual(viewModel.state, .loading)
        XCTAssertEqual(service.requestCount, 0)
    }

    func testStartLoadsFirstCat() async {
        viewModel.start()
        await service.waitForRequests(1)
        XCTAssertEqual(viewModel.state, .loading)

        await finish { service.succeed(.milo) }
        XCTAssertEqual(viewModel.state, .loaded(.milo))
        XCTAssertNil(viewModel.currentTask)
        XCTAssertEqual(service.requestedBreeds, [nil])
    }

    func testOnlyOneRequestInFlight() async {
        viewModel.start()
        viewModel.start()
        viewModel.next()
        viewModel.retry()
        await service.waitForRequests(1)
        for _ in 0..<20 { await Task.yield() }
        XCTAssertEqual(service.requestCount, 1, "taps while loading must not start another request")

        await finish { service.succeed(.milo) }
        XCTAssertEqual(viewModel.state, .loaded(.milo))
    }

    func testStartIsIdempotentAfterLoading() async {
        viewModel.start()
        await service.waitForRequests(1)
        await finish { service.succeed(.milo) }

        viewModel.start()   // e.g. the screen appearing again
        for _ in 0..<20 { await Task.yield() }
        XCTAssertEqual(service.requestCount, 1)
        XCTAssertEqual(viewModel.state, .loaded(.milo))
    }

    func testNextReplacesTheCat() async {
        viewModel.start()
        await service.waitForRequests(1)
        await finish { service.succeed(.milo) }

        viewModel.next()
        XCTAssertEqual(viewModel.state, .loading, "next shows loading immediately")
        await service.waitForRequests(2)
        await finish { service.succeed(.luna) }
        XCTAssertEqual(viewModel.state, .loaded(.luna))
    }

    func testFailureThenRetryUsesTheSameService() async {
        viewModel.start()
        await service.waitForRequests(1)
        await finish { service.fail() }
        XCTAssertEqual(viewModel.state, .failed)

        viewModel.retry()
        XCTAssertEqual(viewModel.state, .loading)
        await service.waitForRequests(2)
        await finish { service.succeed(.milo) }
        XCTAssertEqual(viewModel.state, .loaded(.milo))
        XCTAssertEqual(service.requestCount, 2, "retry goes to the same service instance")
    }

    func testNextIsAllowedFromTheErrorState() async {
        viewModel.start()
        await service.waitForRequests(1)
        await finish { service.fail() }

        viewModel.next()
        await service.waitForRequests(2)
        await finish { service.succeed(.milo) }
        XCTAssertEqual(viewModel.state, .loaded(.milo))
    }

    func testFailedNextLeavesTheErrorState() async {
        viewModel.start()
        await service.waitForRequests(1)
        await finish { service.succeed(.milo) }

        viewModel.next()
        await service.waitForRequests(2)
        await finish { service.fail() }
        XCTAssertEqual(viewModel.state, .failed)
    }

    func testEveryTransitionIsReported() async {
        viewModel.start()
        await service.waitForRequests(1)
        await finish { service.fail() }
        viewModel.retry()
        await service.waitForRequests(2)
        await finish { service.succeed(.milo) }

        XCTAssertEqual(observedStates, [.loading, .failed, .loading, .loaded(.milo)])
    }

    // MARK: - T4: saving the displayed cat

    func testFavoriteSavesTheLoadedCatOnce() async {
        await loadMilo()
        XCTAssertFalse(viewModel.isCurrentCatSaved)

        viewModel.favorite()
        XCTAssertTrue(viewModel.isCurrentCatSaved)
        viewModel.favorite()
        XCTAssertEqual(store.cats, [.milo], "saving twice is idempotent")
    }

    func testFavoriteDoesNothingWhileLoading() async {
        viewModel.start()
        await service.waitForRequests(1)
        viewModel.favorite()
        XCTAssertEqual(store.cats, [])
        XCTAssertFalse(viewModel.isCurrentCatSaved)
        await finish { service.succeed(.milo) }
    }

    func testFavoriteDoesNothingAfterFailure() async {
        viewModel.start()
        await service.waitForRequests(1)
        await finish { service.fail() }
        viewModel.favorite()
        XCTAssertEqual(store.cats, [])
    }

    func testSavedFlagFollowsTheStore() async {
        await loadMilo()
        viewModel.favorite()
        store.remove(id: "milo")   // e.g. removed on the favorites tab
        XCTAssertFalse(viewModel.isCurrentCatSaved)
    }

    func testFavoriteDoesNotReportAStateTransition() async {
        await loadMilo()
        let before = observedStates
        viewModel.favorite()
        XCTAssertEqual(observedStates, before, "saving is not a discovery state change")
        XCTAssertEqual(service.requestCount, 1, "saving never requests a cat")
    }

    // MARK: - R-27: removing the displayed cat from favorites

    func testUnfavoriteRemovesTheDisplayedCat() async {
        await loadMilo()
        viewModel.favorite()
        viewModel.unfavorite()
        XCTAssertEqual(store.cats, [])
        XCTAssertFalse(viewModel.isCurrentCatSaved)
        XCTAssertEqual(service.requestCount, 1, "removing never requests a cat")
    }

    func testUnfavoriteKeepsOtherFavorites() async {
        store.add(.luna)
        await loadMilo()
        viewModel.favorite()
        viewModel.unfavorite()
        XCTAssertEqual(store.cats, [.luna])
    }

    func testUnfavoriteDoesNothingWithoutALoadedCat() async {
        store.add(.milo)
        viewModel.start()
        await service.waitForRequests(1)
        viewModel.unfavorite()   // still loading
        XCTAssertEqual(store.cats, [.milo])
        await finish { service.succeed(.milo) }
    }

    // MARK: - T6: breed filter

    func testSelectingABreedRequestsThatBreedAndUpdatesTheSelectionImmediately() async {
        await loadMilo()
        viewModel.selectBreed(.tabby)
        XCTAssertEqual(viewModel.selectedBreed, .tabby, "selection changes on tap (R-19)")
        XCTAssertEqual(viewModel.state, .loading)
        XCTAssertEqual(BreedFilterStore(fileURL: directory.appendingPathComponent("BreedFilter.json")).selection, .tabby,
                       "selection is persisted immediately (R-19)")

        await service.waitForRequests(2)
        XCTAssertEqual(service.requestedBreeds, [nil, "tabby"])
        await finish { service.succeed(.milo) }
        XCTAssertEqual(viewModel.state, .loaded(.milo))
    }

    func testNextAndRetryUseTheActiveFilter() async {
        await loadMilo()
        viewModel.selectBreed(.siamese)
        await service.waitForRequests(2)
        await finish { service.succeed(.luna) }

        viewModel.next()
        await service.waitForRequests(3)
        await finish { service.fail() }
        viewModel.retry()
        await service.waitForRequests(4)
        await finish { service.succeed(.luna) }

        XCTAssertEqual(service.requestedBreeds, [nil, "siamese", "siamese", "siamese"])
    }

    func testSelectingWhileLoadingCancelsThenRequestsWithoutAnError() async {
        viewModel.start()
        await service.waitForRequests(1)

        viewModel.selectBreed(.tabby)   // the first request is still pending
        await service.waitForRequests(2)
        XCTAssertEqual(service.maxInFlight, 1, "the new request starts only after the cancelled one finished")
        XCTAssertEqual(service.requestedBreeds, [nil, "tabby"])
        XCTAssertEqual(viewModel.state, .loading)

        await finish { service.succeed(.milo) }
        XCTAssertEqual(viewModel.state, .loaded(.milo))
        XCTAssertFalse(observedStates.contains(.failed), "a cancelled request must not show an error")
    }

    func testRapidFilterTapsStillKeepOneRequestInFlight() async {
        viewModel.start()
        await service.waitForRequests(1)
        viewModel.selectBreed(.tabby)
        viewModel.selectBreed(.siamese)
        viewModel.selectBreed(.all)
        await service.waitForRequests(2)
        for _ in 0..<50 { await Task.yield() }

        XCTAssertEqual(service.maxInFlight, 1)
        XCTAssertEqual(service.requestedBreeds, [nil, nil], "superseded selections never reach the service")
        XCTAssertEqual(viewModel.selectedBreed, .all)
        await finish { service.succeed(.luna) }
        XCTAssertEqual(viewModel.state, .loaded(.luna))
    }

    func testTappingTheActiveFilterRequestsAgain() async {
        await loadMilo()
        viewModel.selectBreed(.all)   // R-18: every tap requests
        await service.waitForRequests(2)
        XCTAssertEqual(service.requestedBreeds, [nil, nil])
        await finish { service.succeed(.luna) }
    }

    func testStartUsesThePersistedFilter() async {
        breedStore.select(.siamese)
        viewModel.start()
        await service.waitForRequests(1)
        XCTAssertEqual(service.requestedBreeds, ["siamese"])
        await finish { service.succeed(.luna) }
    }

    func testFixtureFilteredSequencesShareOneService() async {
        let viewModel = DiscoveryViewModel(service: FixtureCatService(), favoritesStore: store, breedFilterStore: breedStore)
        var ids: [String] = []
        func record() async {
            await viewModel.currentTask?.value
            if case .loaded(let cat) = viewModel.state { ids.append(cat.id) }
        }
        viewModel.start(); await record()                 // all: milo
        viewModel.selectBreed(.tabby); await record()     // tabby: milo
        viewModel.next(); await record()                  // tabby: leo
        viewModel.next(); await record()                  // tabby: milo
        viewModel.selectBreed(.siamese); await record()   // siamese: luna
        viewModel.next(); await record()                  // siamese: luna
        viewModel.selectBreed(.all); await record()       // all continues: luna
        XCTAssertEqual(ids, ["milo", "milo", "leo", "milo", "luna", "luna", "luna"])
    }

    // Integration with the real fixture (about 1 s per request).

    func testFixtureFailFirstThenRetryReturnsMilo() async {
        let viewModel = DiscoveryViewModel(service: FixtureCatService(failFirst: true), favoritesStore: store, breedFilterStore: breedStore)
        viewModel.start()
        await viewModel.currentTask?.value
        XCTAssertEqual(viewModel.state, .failed)

        viewModel.retry()
        await viewModel.currentTask?.value
        XCTAssertEqual(viewModel.state, .loaded(.milo))
    }

    func testFixtureNextCyclesLunaLeoMilo() async {
        let viewModel = DiscoveryViewModel(service: FixtureCatService(), favoritesStore: store, breedFilterStore: breedStore)
        viewModel.start()
        await viewModel.currentTask?.value
        var ids: [String] = []
        for _ in 0..<3 {
            viewModel.next()
            await viewModel.currentTask?.value
            if case .loaded(let cat) = viewModel.state { ids.append(cat.id) }
        }
        XCTAssertEqual(ids, ["luna", "leo", "milo"])
    }
}
