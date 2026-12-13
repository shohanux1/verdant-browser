import UIKit

enum OrientationPreference: String, CaseIterable, Identifiable, Codable {
    case auto
    case portrait
    case landscape

    var id: String { rawValue }

    var title: String {
        switch self {
        case .auto: "Auto"
        case .portrait: "Portrait"
        case .landscape: "Landscape"
        }
    }

    var mask: UIInterfaceOrientationMask {
        switch self {
        case .auto: .allButUpsideDown
        case .portrait: .portrait
        case .landscape: .landscape
        }
    }
}

extension UIInterfaceOrientation {
    var mask: UIInterfaceOrientationMask? {
        switch self {
        case .portrait: .portrait
        case .portraitUpsideDown: .portraitUpsideDown
        case .landscapeLeft: .landscapeLeft
        case .landscapeRight: .landscapeRight
        case .unknown: nil
        @unknown default: nil
        }
    }
}

/// Owns the app's orientation lock. The user's preference applies normally; while
/// web or native video is fullscreen every orientation is allowed, and on exit the
/// preference and the orientation from before fullscreen are restored.
@MainActor
final class OrientationManager {
    static let shared = OrientationManager()

    private(set) var preference: OrientationPreference = .auto
    private(set) var isMediaFullscreen = false
    private var orientationBeforeMedia: UIInterfaceOrientation?

    var supportedOrientations: UIInterfaceOrientationMask {
        Self.supportedOrientations(preference: preference, mediaFullscreen: isMediaFullscreen)
    }

    nonisolated static func supportedOrientations(
        preference: OrientationPreference,
        mediaFullscreen: Bool
    ) -> UIInterfaceOrientationMask {
        mediaFullscreen ? .allButUpsideDown : preference.mask
    }

    /// The orientations to request when leaving fullscreen: the previous orientation if the
    /// preference still allows it, otherwise whatever the preference allows.
    nonisolated static func restoreTarget(
        previous: UIInterfaceOrientation?,
        allowed: UIInterfaceOrientationMask
    ) -> UIInterfaceOrientationMask {
        if let previousMask = previous?.mask, allowed.contains(previousMask) {
            return previousMask
        }
        return allowed
    }

    func setPreference(_ newValue: OrientationPreference) {
        guard newValue != preference else { return }
        preference = newValue
        guard !isMediaFullscreen else { return }
        applyGeometry(target: preference.mask)
    }

    func setMediaFullscreen(_ active: Bool) {
        guard active != isMediaFullscreen else { return }
        if active {
            orientationBeforeMedia = activeScene?.interfaceOrientation
            isMediaFullscreen = true
            // Only widen the allowed set; the user rotates the device to go landscape.
            refreshSupportedOrientations()
        } else {
            isMediaFullscreen = false
            let target = Self.restoreTarget(previous: orientationBeforeMedia, allowed: preference.mask)
            orientationBeforeMedia = nil
            applyGeometry(target: target)
        }
    }

    private var activeScene: UIWindowScene? {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        return scenes.first { $0.activationState == .foregroundActive } ?? scenes.first
    }

    private func refreshSupportedOrientations() {
        guard let scene = activeScene else { return }
        for window in scene.windows {
            window.rootViewController?.setNeedsUpdateOfSupportedInterfaceOrientations()
        }
    }

    private func applyGeometry(target: UIInterfaceOrientationMask) {
        guard let scene = activeScene else { return }
        refreshSupportedOrientations()
        scene.requestGeometryUpdate(.iOS(interfaceOrientations: target)) { error in
            Log.app.debug("Geometry update declined: \(error.localizedDescription, privacy: .public)")
        }
    }
}
