import Foundation
import os

/// Saved cats in insertion order, persisted as a JSON file (R-7, R-8).
/// Every change is written to disk immediately (R-15), so a terminated process loses nothing.
/// One instance is created in the composition root and shared by both screens (R-13).
@MainActor
final class FavoritesStore {
    /// On-disk format: `{"version":1,"cats":[...]}`.
    private struct Envelope: Codable {
        let version: Int
        let cats: [Cat]
    }

    static let formatVersion = 1

    /// Saved cats, earliest first.
    private(set) var cats: [Cat]

    private let fileURL: URL
    private let logger = Logger(subsystem: "org.kse.Catinder", category: "FavoritesStore")

    init(fileURL: URL) {
        self.fileURL = fileURL
        self.cats = Self.load(from: fileURL, logger: logger)
    }

    /// `Application Support/Favorites.json` inside the app container.
    /// `nonisolated`: it only builds a path, and it is used as a default argument.
    nonisolated static func defaultFileURL() -> URL {
        URL.applicationSupportDirectory.appendingPathComponent("Favorites.json")
    }

    func contains(id: String) -> Bool {
        cats.contains { $0.id == id }
    }

    /// Appends `cat` unless a cat with the same ID is already saved.
    /// - Returns: `true` if the cat was added, `false` if it was already saved.
    @discardableResult
    func add(_ cat: Cat) -> Bool {
        guard !contains(id: cat.id) else { return false }
        cats.append(cat)
        save()
        return true
    }

    func remove(id: String) {
        let countBefore = cats.count
        cats.removeAll { $0.id == id }
        if cats.count != countBefore { save() }
    }

    /// Used by `CATINDER_RESET=1`.
    func removeAll() {
        cats = []
        save()
    }

    // MARK: - Disk

    private func save() {
        do {
            try FileManager.default.createDirectory(at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
            let data = try JSONEncoder().encode(Envelope(version: Self.formatVersion, cats: cats))
            try data.write(to: fileURL, options: .atomic)
        } catch {
            // R-21: keep the in-memory change; the error is only logged.
            logger.error("Saving favorites failed: \(error.localizedDescription, privacy: .public)")
        }
    }

    private static func load(from fileURL: URL, logger: Logger) -> [Cat] {
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return [] }
        do {
            let envelope = try JSONDecoder().decode(Envelope.self, from: Data(contentsOf: fileURL))
            guard envelope.version == formatVersion else {
                logger.error("Unsupported favorites version \(envelope.version); starting empty")
                return []
            }
            return envelope.cats
        } catch {
            logger.error("Unreadable favorites file; starting empty: \(error.localizedDescription, privacy: .public)")
            return []
        }
    }
}
