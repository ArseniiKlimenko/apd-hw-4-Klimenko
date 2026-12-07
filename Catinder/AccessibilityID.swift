/// Accessibility identifiers from the assignment's contract, kept in one place.
enum AccessibilityID {
    static let navDiscovery = "nav.discovery"
    static let navFavorites = "nav.favorites"

    static let catLoading = "cat.loading"
    static let catImage = "cat.image"
    static let catName = "cat.name"
    static let catError = "cat.error"
    static let catRetry = "cat.retry"
    static let catNext = "cat.next"
    static let catFavorite = "cat.favorite"

    static let favoritesEmpty = "favorites.empty"
    static func favorite(_ catID: String) -> String { "favorite.\(catID)" }
    static func favoriteRemove(_ catID: String) -> String { "favorite.remove.\(catID)" }

    static let breedSelection = "breed.selection"
    static func breed(_ filter: BreedFilter) -> String { "breed.\(filter.rawValue)" }
}
