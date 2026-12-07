import UIKit

/// Composition root: the one place that turns a `LaunchConfiguration` into the app's object graph.
/// Shared dependencies (the cat service, the favorites store) are created here once
/// and injected into the screens that need them (R-13).
enum AppComposition {
    static func makeRootViewController(
        configuration: LaunchConfiguration,
        favoritesFileURL: URL = FavoritesStore.defaultFileURL()
    ) -> UIViewController {
        // The store is created and, if requested, reset before any screen exists.
        let favoritesStore = makeFavoritesStore(configuration: configuration, fileURL: favoritesFileURL)

        let discoveryViewModel = DiscoveryViewModel(service: configuration.makeCatService(), favoritesStore: favoritesStore)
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
}
