import UIKit

/// One saved cat: image, name (`favorite.<id>`, value = id), breed, and a Remove button
/// (`favorite.remove.<id>`). Identifiers are set on every `configure` because cells are reused.
final class FavoriteCell: UITableViewCell {
    static let reuseIdentifier = "FavoriteCell"

    private let catImageView = UIImageView()
    private let nameLabel = UILabel()
    private let breedLabel = UILabel()
    private let removeButton = UIButton(configuration: .tinted())
    private var onRemove: (() -> Void)?

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        selectionStyle = .none
        configureViews()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    override func prepareForReuse() {
        super.prepareForReuse()
        onRemove = nil
    }

    func configure(with cat: Cat, onRemove: @escaping () -> Void) {
        catImageView.image = UIImage(systemName: cat.imageName)
        catImageView.tintColor = CatAppearance.tintColor(forCatID: cat.id)   // R-28
        nameLabel.text = cat.id.capitalized
        nameLabel.accessibilityIdentifier = AccessibilityID.favorite(cat.id)
        nameLabel.accessibilityValue = cat.id   // contract: value is the cat ID
        breedLabel.text = cat.breedName
        removeButton.accessibilityIdentifier = AccessibilityID.favoriteRemove(cat.id)
        removeButton.accessibilityLabel = "Remove \(cat.id.capitalized)"
        self.onRemove = onRemove
    }

    private func configureViews() {
        catImageView.contentMode = .scaleAspectFit
        catImageView.preferredSymbolConfiguration = UIImage.SymbolConfiguration(textStyle: .title1)

        nameLabel.font = .preferredFont(forTextStyle: .headline)
        nameLabel.adjustsFontForContentSizeCategory = true
        breedLabel.font = .preferredFont(forTextStyle: .subheadline)
        breedLabel.adjustsFontForContentSizeCategory = true
        breedLabel.textColor = .secondaryLabel

        removeButton.configuration?.title = "Remove"
        removeButton.configuration?.baseForegroundColor = .systemRed
        removeButton.configuration?.baseBackgroundColor = .systemRed
        removeButton.addAction(UIAction { [weak self] _ in self?.onRemove?() }, for: .touchUpInside)

        let text = UIStackView(arrangedSubviews: [nameLabel, breedLabel])
        text.axis = .vertical
        text.spacing = 2

        let row = UIStackView(arrangedSubviews: [catImageView, text, removeButton])
        row.axis = .horizontal
        row.alignment = .center
        row.spacing = 12
        row.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(row)

        catImageView.setContentHuggingPriority(.required, for: .horizontal)
        removeButton.setContentHuggingPriority(.required, for: .horizontal)
        removeButton.setContentCompressionResistancePriority(.required, for: .horizontal)

        let margins = contentView.layoutMarginsGuide
        NSLayoutConstraint.activate([
            row.leadingAnchor.constraint(equalTo: margins.leadingAnchor),
            row.trailingAnchor.constraint(equalTo: margins.trailingAnchor),
            row.topAnchor.constraint(equalTo: margins.topAnchor),
            row.bottomAnchor.constraint(equalTo: margins.bottomAnchor),
            catImageView.widthAnchor.constraint(equalToConstant: 44)
        ])
    }
}
