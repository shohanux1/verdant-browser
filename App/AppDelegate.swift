import UIKit

/// Exists so orientation can be locked at runtime. UIKit asks every window for its
/// supported orientations here, including the window WebKit uses for fullscreen video.
final class AppDelegate: NSObject, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        supportedInterfaceOrientationsFor window: UIWindow?
    ) -> UIInterfaceOrientationMask {
        OrientationManager.shared.supportedOrientations
    }
}
