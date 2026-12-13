import UIKit

enum AppTheme: String, CaseIterable, Identifiable, Codable {
    case light
    case dark
    case system

    var id: String { rawValue }

    var title: String {
        switch self {
        case .light: "Light"
        case .dark: "Dark"
        case .system: "System"
        }
    }

    var userInterfaceStyle: UIUserInterfaceStyle {
        switch self {
        case .light: .light
        case .dark: .dark
        case .system: .unspecified
        }
    }
}

/// Applies the chosen theme to the app's windows so sheets, alerts and menus follow it.
/// Web content keeps following the system appearance (see `WebViewStore`).
@MainActor
enum AppearanceManager {
    static func apply(_ theme: AppTheme) {
        for scene in UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }) {
            for window in scene.windows {
                window.overrideUserInterfaceStyle = theme.userInterfaceStyle
            }
        }
    }

    /// The device-wide appearance, unaffected by the app's window override.
    static var systemStyle: UIUserInterfaceStyle {
        let scene = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
        return scene?.screen.traitCollection.userInterfaceStyle ?? .unspecified
    }
}
