import UIKit

/// Favorites tab: saved cats top to bottom in insertion order (R-9), or `favorites.empty`.
/// Reads and removes through the shared store directly (R-24) and re-reads it on every
/// appearance (R-14), so cats saved on discovery show up after switching tabs.
final class FavoritesViewController: UIViewController {
    private let store: FavoritesStore
    private var cats: [Cat] = []

    private let tableView = UITableView(frame: .zero, style: .insetGrouped)
    private let emptyLabel = UILabel()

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
        view.backgroundColor = .systemGroupedBackground
        configureViews()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        reload()
    }

    private func reload() {
        cats = store.cats
        tableView.reloadData()
        emptyLabel.isHidden = !cats.isEmpty
        tableView.isHidden = cats.isEmpty
    }

    private func remove(catID: String) {
        store.remove(id: catID)
        reload()
    }

    private func configureViews() {
        let titleLabel = UILabel()
        titleLabel.text = "Saved cats"
        titleLabel.font = .preferredFont(forTextStyle: .largeTitle)
        titleLabel.adjustsFontForContentSizeCategory = true
        titleLabel.accessibilityTraits = .header

        emptyLabel.text = "No saved cats yet. Tap Favorite on the Discover tab."
        emptyLabel.font = .preferredFont(forTextStyle: .body)
        emptyLabel.adjustsFontForContentSizeCategory = true
        emptyLabel.textColor = .secondaryLabel
        emptyLabel.textAlignment = .center
        emptyLabel.numberOfLines = 0
        emptyLabel.accessibilityIdentifier = AccessibilityID.favoritesEmpty

        tableView.dataSource = self
        tableView.register(FavoriteCell.self, forCellReuseIdentifier: FavoriteCell.reuseIdentifier)
        tableView.backgroundColor = .clear

        for subview in [titleLabel, tableView, emptyLabel] {
            subview.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview(subview)
        }
        let guide = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            titleLabel.topAnchor.constraint(equalTo: guide.topAnchor, constant: 16),
            titleLabel.leadingAnchor.constraint(equalTo: guide.leadingAnchor, constant: 20),
            titleLabel.trailingAnchor.constraint(lessThanOrEqualTo: guide.trailingAnchor, constant: -20),

            tableView.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 8),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            emptyLabel.centerYAnchor.constraint(equalTo: guide.centerYAnchor),
            emptyLabel.leadingAnchor.constraint(equalTo: guide.leadingAnchor, constant: 32),
            emptyLabel.trailingAnchor.constraint(equalTo: guide.trailingAnchor, constant: -32)
        ])
    }
}

extension FavoritesViewController: UITableViewDataSource {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        cats.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: FavoriteCell.reuseIdentifier, for: indexPath)
        let cat = cats[indexPath.row]
        (cell as? FavoriteCell)?.configure(with: cat) { [weak self] in
            self?.remove(catID: cat.id)
        }
        return cell
    }
}
