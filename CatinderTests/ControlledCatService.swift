import XCTest
@testable import Catinder

/// Test double for `CatService`: every request stays pending until the test resolves it.
/// Lets unit tests observe the "in flight" state and count requests deterministically.
@MainActor
final class ControlledCatService: CatService {
    struct Failure: Error {}

    private(set) var requestedBreeds: [String?] = []
    private var pending: [CheckedContinuation<Cat, Error>] = []

    var requestCount: Int { requestedBreeds.count }
    var pendingCount: Int { pending.count }

    func nextCat(breedID: String?) async throws -> Cat {
        requestedBreeds.append(breedID)
        return try await withCheckedThrowingContinuation { continuation in
            pending.append(continuation)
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
        pending.removeFirst().resume(returning: cat)
    }

    func fail() {
        pending.removeFirst().resume(throwing: Failure())
    }
}

/// Shortcuts to the fixture's cats (read from the fixture, not duplicated).
@MainActor
extension Cat {
    static var milo: Cat { FixtureCatService.cats[0] }
    static var luna: Cat { FixtureCatService.cats[1] }
    static var leo: Cat { FixtureCatService.cats[2] }
}
