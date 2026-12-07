import UIKit

/// Favorites tab. Receives the shared store (T3); T4 adds the list.
final class FavoritesViewController: UIViewController {
    private let store: FavoritesStore

    init(store: FavoritesStore) {
        self.store = store
        super.init(nibName: nil, bundle: nil)
        tabBarItem = UITabBarItem(title: "Favorites", image: UIImage(systemName: "heart"), selectedImage: UIImage(systemName: "heart.fill"))
        tabBarItem.accessibilityIdentifier = AccessibilityID.navFavorites
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
    }
}
