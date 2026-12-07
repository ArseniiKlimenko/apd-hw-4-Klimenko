import Foundation

/// Discovery screen logic, independent of UIKit (R-2).
/// Owns the launch's cat service and guarantees at most one request in flight (R-5).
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
    private var hasStarted = false

    init(service: any CatService) {
        self.service = service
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
