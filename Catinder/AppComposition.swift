import UIKit

/// Composition root: the one place that turns a `LaunchConfiguration` into the app's object graph.
/// Shared dependencies (the cat service, the favorites store, the breed filter store) are created
/// here once and injected into the screens that need them (R-13).
enum AppComposition {
    static func makeRootViewController(
        configuration: LaunchConfiguration,
        favoritesFileURL: URL = FavoritesStore.defaultFileURL(),
        breedFilterFileURL: URL = BreedFilterStore.defaultFileURL()
    ) -> UIViewController {
        // Stores are created and, if requested, reset before any screen exists.
        let favoritesStore = makeFavoritesStore(configuration: configuration, fileURL: favoritesFileURL)
        let breedFilterStore = makeBreedFilterStore(configuration: configuration, fileURL: breedFilterFileURL)

        let discoveryViewModel = DiscoveryViewModel(
            service: configuration.makeCatService(),
            favoritesStore: favoritesStore,
            breedFilterStore: breedFilterStore
        )
        let discovery = DiscoveryViewController(viewModel: discoveryViewModel)
        let favorites = FavoritesViewController(store: favoritesStore)

        let tabs = UITabBarController()
        tabs.viewControllers = [discovery, favorites]
        tabs.selectedIndex = 0   // discovery is initially selected
        return tabs
    }

    /// Opens the persisted favorites; clears them only for `CATINDER_RESET=1`.
    /// A launch without the flag never erases favorites.
    static func makeFavoritesStore(configuration: LaunchConfiguration, fileURL: URL) -> FavoritesStore {
        let store = FavoritesStore(fileURL: fileURL)
        if configuration.shouldReset {
            store.removeAll()
        }
        return store
    }

    /// Opens the persisted breed filter; `CATINDER_RESET=1` restores `all`.
    static func makeBreedFilterStore(configuration: LaunchConfiguration, fileURL: URL) -> BreedFilterStore {
        let store = BreedFilterStore(fileURL: fileURL)
        if configuration.shouldReset {
            store.reset()
        }
        return store
    }
}
