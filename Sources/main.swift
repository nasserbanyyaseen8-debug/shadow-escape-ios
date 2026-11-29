import UIKit

@main
final class AppDelegate: UIResponder, UIApplicationDelegate {
    var window: UIWindow?

    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        _ = Sound.shared
        let w = UIWindow(frame: UIScreen.main.bounds)
        let nav = UINavigationController(rootViewController: MainMenuViewController())
        nav.isNavigationBarHidden = true
        nav.interactivePopGestureRecognizer?.isEnabled = false
        w.rootViewController = nav
        w.makeKeyAndVisible()
        window = w
        return true
    }
}
