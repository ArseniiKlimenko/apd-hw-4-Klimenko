import Foundation

/// Discovery screen logic, independent of UIKit (R-2).
/// Owns the launch's cat service and guarantees at most one request in flight (R-5).
/// Saves the displayed cat into the shared favorites store (R-13, R-24).
/// Requests use the persisted breed filter (bonus, R-12, R-16, R-18, R-19).
@MainActor
final class DiscoveryViewModel {
    enum State: Equatable {
        case loading
        case loaded(Cat)
        case failed
    }

    /// Current state; every assignment is reported through `onStateChange`.
    private(set) var state: State = .loading {
        didSet { onStateChange?(state) }
    }

    /// The single listener (the view controller). Called on the main actor after each state change.
    var onStateChange: ((State) -> Void)?

    /// The request in flight, or `nil`. Internal so tests can await its completion.
    private(set) var currentTask: Task<Void, Never>?

    private let service: any CatService
    private let favoritesStore: FavoritesStore
    private let breedFilterStore: BreedFilterStore
    private var hasStarted = false
    /// Incremented for every request; only the latest one may change `state` or clear `currentTask`.
    private var requestGeneration = 0

    init(service: any CatService, favoritesStore: FavoritesStore, breedFilterStore: BreedFilterStore) {
        self.service = service
        self.favoritesStore = favoritesStore
        self.breedFilterStore = breedFilterStore
    }

    /// `true` when a cat is displayed and it is in the favorites store (R-23).
    /// Read from the store, so it reflects removals made on the favorites tab.
    var isCurrentCatSaved: Bool {
        guard case .loaded(let cat) = state else { return false }
        return favoritesStore.contains(id: cat.id)
    }

    /// The active breed filter (persisted).
    var selectedBreed: BreedFilter {
        breedFilterStore.selection
    }

    /// Requests the first cat. Runs only once per view model, so the screen
    /// re-appearing (tab switch) never starts another request.
    func start() {
        guard !hasStarted else { return }
        hasStarted = true
        requestNextCat()
    }

    /// `cat.next`: request another cat from the same service.
    func next() {
        requestNextCat()
    }

    /// `cat.retry`: request the next result from the same service after a failure.
    func retry() {
        requestNextCat()
    }

    /// `cat.favorite`: saves the displayed cat. Idempotent; does nothing unless a cat is loaded.
    /// Not a state transition, so `onStateChange` is not called; the view re-renders itself.
    func favorite() {
        guard case .loaded(let cat) = state else { return }
        favoritesStore.add(cat)
    }

    /// R-27 (long press on a saved `cat.favorite`): removes the displayed cat from favorites.
    /// Does nothing unless a cat is loaded; never requests a cat.
    func unfavorite() {
        guard case .loaded(let cat) = state else { return }
        favoritesStore.remove(id: cat.id)
    }

    /// `breed.<key>`: select a filter and request a cat for it.
    /// The selection changes and is saved immediately (R-19). Every tap requests, even on the
    /// active filter (R-18). A pending request is cancelled, and the new one starts only after
    /// it has finished, so at most one request is ever in flight (R-12).
    func selectBreed(_ filter: BreedFilter) {
        hasStarted = true
        breedFilterStore.select(filter)
        let previous = currentTask
        previous?.cancel()
        startRequest(after: previous)
    }

    private func requestNextCat() {
        // Checked and set synchronously, before any `await`,
        // so a second tap while a request is suspended is ignored.
        guard currentTask == nil else { return }
        startRequest(after: nil)
    }

    private func startRequest(after previous: Task<Void, Never>?) {
        requestGeneration += 1
        let generation = requestGeneration
        let breedID = breedFilterStore.selection.breedID
        state = .loading
        currentTask = Task {
            await previous?.value   // a cancelled request finishes before the next one starts
            defer {
                if generation == requestGeneration { currentTask = nil }
            }
            // Superseded by another filter tap while waiting: never reach the service.
            guard !Task.isCancelled else { return }
            do {
                let cat = try await service.nextCat(breedID: breedID)
                if generation == requestGeneration { state = .loaded(cat) }
            } catch {
                // A cancelled request is replaced by a newer one and must not show an error.
                if generation == requestGeneration, !(error is CancellationError) { state = .failed }
            }
        }
    }
}
