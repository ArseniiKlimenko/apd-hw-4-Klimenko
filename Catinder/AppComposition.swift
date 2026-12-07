import UIKit

/// Composition root: the one place that turns a `LaunchConfiguration` into the app's object graph.
/// Shared dependencies (the cat service now, the favorites store from T3) are created here once
/// and injected into the screens that need them.
enum AppComposition {
    static func makeRootViewController(configuration: LaunchConfiguration) -> UIViewController {
        let discovery = DiscoveryViewController(service: configuration.makeCatService())
        let favorites = FavoritesViewController()

        let tabs = UITabBarController()
        tabs.viewControllers = [discovery, favorites]
        tabs.selectedIndex = 0   // discovery is initially selected
        return tabs
    }
}
