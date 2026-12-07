import Foundation

/// Discovery screen logic, independent of UIKit (R-2).
/// Owns the launch's cat service and guarantees at most one request in flight (R-5).
/// Saves the displayed cat into the shared favorites store (R-13, R-24).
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
    private var hasStarted = false

    init(service: any CatService, favoritesStore: FavoritesStore) {
        self.service = service
        self.favoritesStore = favoritesStore
    }

    /// `true` when a cat is displayed and it is in the favorites store (R-23).
    /// Read from the store, so it reflects removals made on the favorites tab.
    var isCurrentCatSaved: Bool {
        guard case .loaded(let cat) = state else { return false }
        return favoritesStore.contains(id: cat.id)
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

    private func requestNextCat() {
        // The flag is checked and set synchronously, before any `await`,
        // so a second tap while the first request is suspended is ignored.
        guard currentTask == nil else { return }
        state = .loading
        currentTask = Task {
            do {
                let cat = try await service.nextCat(breedID: nil)
                state = .loaded(cat)
            } catch {
                state = .failed
            }
            currentTask = nil
        }
    }
}
