import UIKit

/// Discovery tab. T1: placeholder that owns the launch's cat service; T2 adds the view model and UI.
final class DiscoveryViewController: UIViewController {
    private let service: any CatService

    init(service: any CatService) {
        self.service = service
        super.init(nibName: nil, bundle: nil)
        tabBarItem = UITabBarItem(title: "Discover", image: UIImage(systemName: "cat"), selectedImage: UIImage(systemName: "cat.fill"))
        tabBarItem.accessibilityIdentifier = AccessibilityID.navDiscovery
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
    }
}
