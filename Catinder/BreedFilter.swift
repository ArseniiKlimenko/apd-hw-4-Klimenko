import Foundation
import os

/// Bonus breed filter. `rawValue` is the key used in `breed.<key>` and in the `breed.selection` value.
enum BreedFilter: String, Codable, CaseIterable {
    case all
    case tabby
    case siamese

    /// The argument for `CatService.nextCat(breedID:)`.
    var breedID: String? {
        self == .all ? nil : rawValue
    }

    var title: String {
        switch self {
        case .all: "All"
        case .tabby: "Tabby"
        case .siamese: "Siamese"
        }
    }
}

/// The selected filter, persisted as `{"version":1,"selection":"tabby"}` (R-16).
/// Written immediately on every change; unreadable files fall back to `all`.
@MainActor
final class BreedFilterStore {
    private struct Envelope: Codable {
        let version: Int
        let selection: BreedFilter
    }

    static let formatVersion = 1

    private(set) var selection: BreedFilter
    private let fileURL: URL
    private let logger = Logger(subsystem: "org.kse.Catinder", category: "BreedFilterStore")

    init(fileURL: URL) {
        self.fileURL = fileURL
        self.selection = Self.load(from: fileURL, logger: logger)
    }

    /// `Application Support/BreedFilter.json`. `nonisolated`: used as a default argument.
    nonisolated static func defaultFileURL() -> URL {
        URL.applicationSupportDirectory.appendingPathComponent("BreedFilter.json")
    }

    func select(_ filter: BreedFilter) {
        selection = filter
        save()
    }

    /// Used by `CATINDER_RESET=1`.
    func reset() {
        select(.all)
    }

    private func save() {
        do {
            try FileManager.default.createDirectory(at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
            let data = try JSONEncoder().encode(Envelope(version: Self.formatVersion, selection: selection))
            try data.write(to: fileURL, options: .atomic)
        } catch {
            // Same policy as favorites (R-21): keep the in-memory value, log the error.
            logger.error("Saving the breed filter failed: \(error.localizedDescription, privacy: .public)")
        }
    }

    private static func load(from fileURL: URL, logger: Logger) -> BreedFilter {
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return .all }
        do {
            let envelope = try JSONDecoder().decode(Envelope.self, from: Data(contentsOf: fileURL))
            return envelope.version == formatVersion ? envelope.selection : .all
        } catch {
            logger.error("Unreadable breed filter file; using all: \(error.localizedDescription, privacy: .public)")
            return .all
        }
    }
}
