import UIKit

final class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?

    func scene(
        _ scene: UIScene,
        willConnectTo session: UISceneSession,
        options connectionOptions: UIScene.ConnectionOptions
    ) {
        guard let windowScene = scene as? UIWindowScene else { return }
        let configuration = LaunchConfiguration(environment: ProcessInfo.processInfo.environment)
        let window = UIWindow(windowScene: windowScene)
        window.rootViewController = AppComposition.makeRootViewController(configuration: configuration)
        window.makeKeyAndVisible()
        self.window = window
    }
}
