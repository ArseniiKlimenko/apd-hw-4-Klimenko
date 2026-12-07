import UIKit

/// Discovery tab: renders `DiscoveryViewModel.State` and forwards taps (R-2).
/// Visibility per state follows R-4. Controls that are unavailable are hidden *and* disabled,
/// because a disabled control is still hittable for XCUITest.
/// Bonus: three filter buttons and `breed.selection`, always available (R-11, R-12).
final class DiscoveryViewController: UIViewController {
    private let viewModel: DiscoveryViewModel

    private let imageView = UIImageView()
    private let nameLabel = UILabel()
    private let breedLabel = UILabel()
    private let spinner = UIActivityIndicatorView(style: .large)
    private let errorLabel = UILabel()
    private let nextButton = UIButton(configuration: .filled())
    private let favoriteButton = UIButton(configuration: .tinted())
    private let retryButton = UIButton(configuration: .filled())
    private var filterButtons: [BreedFilter: UIButton] = [:]
    private let selectionLabel = UILabel()

    init(viewModel: DiscoveryViewModel) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
        tabBarItem = UITabBarItem(title: "Discover", image: UIImage(systemName: "cat"), selectedImage: UIImage(systemName: "cat.fill"))
        tabBarItem.accessibilityIdentifier = AccessibilityID.navDiscovery
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        configureViews()
        layoutViews()

        viewModel.onStateChange = { [weak self] state in self?.render(state) }
        render(viewModel.state)
        // viewDidLoad runs once per controller, and start() is idempotent:
        // switching tabs never triggers another request.
        viewModel.start()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        // A cat may have been removed on the favorites tab: refresh "Saved" (R-23).
        // Rendering only; no request is started here.
        render(viewModel.state)
    }

    // MARK: - Rendering

    private func render(_ state: DiscoveryViewModel.State) {
        let cat: Cat?
        if case .loaded(let loaded) = state { cat = loaded } else { cat = nil }
        let isLoading = state == .loading
        let isFailed = state == .failed

        spinner.isHidden = !isLoading
        if isLoading { spinner.startAnimating() } else { spinner.stopAnimating() }

        imageView.isHidden = cat == nil
        nameLabel.isHidden = cat == nil
        breedLabel.isHidden = cat == nil
        if let cat {
            imageView.image = UIImage(systemName: cat.imageName)
            imageView.tintColor = CatAppearance.tintColor(forCatID: cat.id)   // R-28
            imageView.accessibilityLabel = "Photo of \(cat.id.capitalized)"
            nameLabel.text = cat.id.capitalized
            nameLabel.accessibilityValue = cat.id   // contract: value is the cat ID
            breedLabel.text = cat.breedName
        }

        errorLabel.isHidden = !isFailed
        setAvailable(retryButton, isFailed)
        setAvailable(nextButton, !isLoading)    // loaded or failed (R-4, option a)
        setAvailable(favoriteButton, cat != nil)
        renderSavedFeedback()
        renderFilter()
    }

    /// `breed.selection` value is the filter key; the selected button reports `isSelected`.
    private func renderFilter() {
        let selected = viewModel.selectedBreed
        selectionLabel.text = "Filter: \(selected.title)"
        selectionLabel.accessibilityValue = selected.rawValue
        for (filter, button) in filterButtons {
            button.isSelected = filter == selected
        }
    }

    /// R-23: "Saved" with a filled heart once the cat is in the store.
    /// The button stays enabled; tapping again is a no-op in the store.
    /// R-27: while saved, a long press opens "Remove from Favorites" (also a VoiceOver action).
    private func renderSavedFeedback() {
        let saved = viewModel.isCurrentCatSaved
        favoriteButton.configuration?.title = saved ? "Saved" : "Favorite"
        favoriteButton.configuration?.image = UIImage(systemName: saved ? "heart.fill" : "heart")
        favoriteButton.menu = saved ? removeFromFavoritesMenu : nil
        favoriteButton.accessibilityHint = saved ? "Touch and hold to remove from favorites." : nil
        favoriteButton.accessibilityCustomActions = saved
            ? [UIAccessibilityCustomAction(name: "Remove from Favorites") { [weak self] _ in
                self?.removeFromFavorites()
                return true
            }]
            : nil
    }

    private lazy var removeFromFavoritesMenu = UIMenu(children: [
        UIAction(title: "Remove from Favorites", image: UIImage(systemName: "heart.slash"), attributes: .destructive) { [weak self] _ in
            self?.removeFromFavorites()
        }
    ])

    private func removeFromFavorites() {
        viewModel.unfavorite()
        renderSavedFeedback()
    }

    private func setAvailable(_ button: UIButton, _ available: Bool) {
        button.isHidden = !available
        button.isEnabled = available
    }

    // MARK: - Setup

    private func configureViews() {
        imageView.contentMode = .scaleAspectFit
        imageView.preferredSymbolConfiguration = UIImage.SymbolConfiguration(pointSize: 140)
        imageView.isAccessibilityElement = true
        imageView.accessibilityIdentifier = AccessibilityID.catImage

        nameLabel.font = .preferredFont(forTextStyle: .largeTitle)
        nameLabel.adjustsFontForContentSizeCategory = true
        nameLabel.textAlignment = .center
        nameLabel.accessibilityIdentifier = AccessibilityID.catName

        breedLabel.font = .preferredFont(forTextStyle: .title3)
        breedLabel.adjustsFontForContentSizeCategory = true
        breedLabel.textColor = .secondaryLabel
        breedLabel.textAlignment = .center

        spinner.hidesWhenStopped = false
        spinner.accessibilityIdentifier = AccessibilityID.catLoading

        errorLabel.text = "Couldn't load a cat. Please try again."
        errorLabel.font = .preferredFont(forTextStyle: .body)
        errorLabel.adjustsFontForContentSizeCategory = true
        errorLabel.textColor = .systemRed
        errorLabel.textAlignment = .center
        errorLabel.numberOfLines = 0
        errorLabel.accessibilityIdentifier = AccessibilityID.catError

        configure(nextButton, title: "Next cat", symbol: "arrow.right", id: AccessibilityID.catNext) { [weak self] in
            self?.viewModel.next()
        }
        configure(retryButton, title: "Retry", symbol: "arrow.clockwise", id: AccessibilityID.catRetry) { [weak self] in
            self?.viewModel.retry()
        }
        configure(favoriteButton, title: "Favorite", symbol: "heart", id: AccessibilityID.catFavorite) { [weak self] in
            guard let self else { return }
            viewModel.favorite()
            renderSavedFeedback()
        }
        // A tap is always the primary action (an idempotent save); the menu needs a long press.
        favoriteButton.showsMenuAsPrimaryAction = false

        for filter in BreedFilter.allCases {
            filterButtons[filter] = makeFilterButton(filter)
        }
        selectionLabel.font = .preferredFont(forTextStyle: .footnote)
        selectionLabel.adjustsFontForContentSizeCategory = true
        selectionLabel.textColor = .secondaryLabel
        selectionLabel.textAlignment = .center
        selectionLabel.accessibilityIdentifier = AccessibilityID.breedSelection
    }

    /// Always visible and enabled: filters stay available while loading (R-12).
    private func makeFilterButton(_ filter: BreedFilter) -> UIButton {
        let button = UIButton(configuration: .gray())
        button.accessibilityIdentifier = AccessibilityID.breed(filter)
        button.configurationUpdateHandler = { button in
            var configuration: UIButton.Configuration = button.isSelected ? .filled() : .gray()
            configuration.title = filter.title
            configuration.cornerStyle = .capsule
            button.configuration = configuration
        }
        button.addAction(UIAction { [weak self] _ in
            // Selecting changes the state to loading, which re-renders the filter too.
            self?.viewModel.selectBreed(filter)
        }, for: .touchUpInside)
        return button
    }

    private func configure(_ button: UIButton, title: String, symbol: String, id: String, action: @escaping () -> Void) {
        button.configuration?.title = title
        button.configuration?.image = UIImage(systemName: symbol)
        button.configuration?.imagePadding = 8
        button.configuration?.buttonSize = .large
        button.accessibilityIdentifier = id
        button.addAction(UIAction { _ in action() }, for: .touchUpInside)
    }

    private func layoutViews() {
        let filterRow = UIStackView(arrangedSubviews: BreedFilter.allCases.compactMap { filterButtons[$0] })
        filterRow.axis = .horizontal
        filterRow.spacing = 8
        let filters = UIStackView(arrangedSubviews: [filterRow, selectionLabel])
        filters.axis = .vertical
        filters.alignment = .center
        filters.spacing = 6
        filters.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(filters)

        let actions = UIStackView(arrangedSubviews: [favoriteButton, nextButton])
        actions.axis = .horizontal
        actions.spacing = 12

        let content = UIStackView(arrangedSubviews: [imageView, nameLabel, breedLabel, spinner, errorLabel, retryButton, actions])
        content.axis = .vertical
        content.alignment = .center
        content.spacing = 16
        content.setCustomSpacing(32, after: breedLabel)
        content.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(content)

        let guide = view.safeAreaLayoutGuide
        // Centered when there is room; never overlapping the filter row.
        let centered = content.centerYAnchor.constraint(equalTo: guide.centerYAnchor)
        centered.priority = .defaultHigh
        NSLayoutConstraint.activate([
            centered,
            filters.topAnchor.constraint(equalTo: guide.topAnchor, constant: 12),
            filters.centerXAnchor.constraint(equalTo: guide.centerXAnchor),
            content.topAnchor.constraint(greaterThanOrEqualTo: filters.bottomAnchor, constant: 16),
            content.centerXAnchor.constraint(equalTo: guide.centerXAnchor),
            content.leadingAnchor.constraint(greaterThanOrEqualTo: guide.leadingAnchor, constant: 24),
            content.trailingAnchor.constraint(lessThanOrEqualTo: guide.trailingAnchor, constant: -24),
            errorLabel.widthAnchor.constraint(lessThanOrEqualTo: guide.widthAnchor, constant: -48)
        ])
    }
}
