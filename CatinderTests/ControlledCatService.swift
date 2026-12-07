import XCTest
@testable import Catinder

/// Test double for `CatService`: every request stays pending until the test resolves it.
/// Lets unit tests observe the "in flight" state and count requests deterministically.
/// Cancelling the calling task finishes its request with `CancellationError`, like the fixture's `Task.sleep`.
@MainActor
final class ControlledCatService: CatService {
    struct Failure: Error {}

    private(set) var requestedBreeds: [String?] = []
    /// The largest number of requests that were pending at the same time.
    private(set) var maxInFlight = 0
    private var pending: [(id: Int, continuation: CheckedContinuation<Cat, Error>)] = []
    private var lastID = 0

    var requestCount: Int { requestedBreeds.count }
    var pendingCount: Int { pending.count }

    func nextCat(breedID: String?) async throws -> Cat {
        requestedBreeds.append(breedID)
        lastID += 1
        let id = lastID
        return try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { continuation in
                pending.append((id, continuation))
                maxInFlight = max(maxInFlight, pending.count)
            }
        } onCancel: {
            Task { @MainActor in self.cancelRequest(id) }
        }
    }

    /// Yields until at least `count` requests have been made (the view model starts them in a `Task`).
    func waitForRequests(_ count: Int, file: StaticString = #filePath, line: UInt = #line) async {
        for _ in 0..<1_000 {
            if requestCount >= count && pending.count > 0 { return }
            await Task.yield()
        }
        XCTFail("expected \(count) request(s), got \(requestCount)", file: file, line: line)
    }

    func succeed(_ cat: Cat) {
        pending.removeFirst().continuation.resume(returning: cat)
    }

    func fail() {
        pending.removeFirst().continuation.resume(throwing: Failure())
    }

    private func cancelRequest(_ id: Int) {
        guard let index = pending.firstIndex(where: { $0.id == id }) else { return }
        pending.remove(at: index).continuation.resume(throwing: CancellationError())
    }
}

/// Shortcuts to the fixture's cats (read from the fixture, not duplicated).
@MainActor
extension Cat {
    static var milo: Cat { FixtureCatService.cats[0] }
    static var luna: Cat { FixtureCatService.cats[1] }
    static var leo: Cat { FixtureCatService.cats[2] }
}
