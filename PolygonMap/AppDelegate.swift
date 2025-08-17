import UIKit
import MapKit

@main
class AppDelegate: UIResponder, UIApplicationDelegate {

    var window: UIWindow?

    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        
        // UIWindowを初期化
        window = UIWindow(frame: UIScreen.main.bounds)
        
        // MapViewControllerをルートビューコントローラに設定
        let mapViewController = MapViewController()
        window?.rootViewController = mapViewController
        
        // windowを可視化
        window?.makeKeyAndVisible()
        
        return true
    }
}
