import Foundation

enum LaunchBehavior: String, CaseIterable, Identifiable {
    case reopenLastPage
    case startOnHomepage

    var id: String { rawValue }

    var title: String {
        switch self {
        case .reopenLastPage: "Reopen Last Page"
        case .startOnHomepage: "Start on Homepage"
        }
    }
}

/// All user settings, persisted to an injected UserDefaults (so tests can use a throwaway suite).
@MainActor
final class SettingsViewModel: ObservableObject {
    enum Keys {
        static let homepage = "settings.homepage"
        static let searchEngine = "settings.searchEngine"
        static let launchBehavior = "settings.launchBehavior"
        static let theme = "settings.theme"
        static let javaScriptEnabled = "settings.javaScriptEnabled"
        static let autoplayEnabled = "settings.autoplayEnabled"
        static let desktopMode = "settings.desktopMode"
        static let orientation = "settings.orientation"
        static let hideToolbarOnScroll = "settings.hideToolbarOnScroll"
        static let alwaysImmersive = "settings.alwaysImmersive"
        static let blockTrackers = "settings.blockTrackers"
        #if DEBUG
        static let showsMemoryOverlay = "debug.showsMemoryOverlay"
        #endif
        static let lastVisitedURL = "session.lastVisitedURL"
    }

    /// Empty means the built-in start page.
    @Published var homepage: String { didSet { defaults.set(homepage, forKey: Keys.homepage) } }
    @Published var searchEngine: SearchEngine { didSet { defaults.set(searchEngine.rawValue, forKey: Keys.searchEngine) } }
    @Published var launchBehavior: LaunchBehavior { didSet { defaults.set(launchBehavior.rawValue, forKey: Keys.launchBehavior) } }
    @Published var theme: AppTheme { didSet { defaults.set(theme.rawValue, forKey: Keys.theme) } }
    @Published var javaScriptEnabled: Bool { didSet { defaults.set(javaScriptEnabled, forKey: Keys.javaScriptEnabled) } }
    @Published var autoplayEnabled: Bool { didSet { defaults.set(autoplayEnabled, forKey: Keys.autoplayEnabled) } }
    @Published var desktopMode: Bool { didSet { defaults.set(desktopMode, forKey: Keys.desktopMode) } }
    @Published var orientation: OrientationPreference { didSet { defaults.set(orientation.rawValue, forKey: Keys.orientation) } }
    @Published var hideToolbarOnScroll: Bool { didSet { defaults.set(hideToolbarOnScroll, forKey: Keys.hideToolbarOnScroll) } }
    @Published var alwaysImmersive: Bool { didSet { defaults.set(alwaysImmersive, forKey: Keys.alwaysImmersive) } }
    @Published var blockTrackers: Bool { didSet { defaults.set(blockTrackers, forKey: Keys.blockTrackers) } }
    #if DEBUG
    /// Shows the app's memory footprint on screen. Not compiled into Release builds.
    @Published var showsMemoryOverlay: Bool { didSet { defaults.set(showsMemoryOverlay, forKey: Keys.showsMemoryOverlay) } }
    #endif
    @Published var lastVisitedURL: URL? { didSet { defaults.set(lastVisitedURL?.absoluteString, forKey: Keys.lastVisitedURL) } }

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        homepage = defaults.string(forKey: Keys.homepage) ?? ""
        searchEngine = defaults.string(forKey: Keys.searchEngine).flatMap(SearchEngine.init(rawValue:)) ?? .duckDuckGo
        launchBehavior = defaults.string(forKey: Keys.launchBehavior).flatMap(LaunchBehavior.init(rawValue:)) ?? .reopenLastPage
        theme = defaults.string(forKey: Keys.theme).flatMap(AppTheme.init(rawValue:)) ?? .dark
        javaScriptEnabled = defaults.object(forKey: Keys.javaScriptEnabled) as? Bool ?? true
        autoplayEnabled = defaults.object(forKey: Keys.autoplayEnabled) as? Bool ?? false
        desktopMode = defaults.object(forKey: Keys.desktopMode) as? Bool ?? false
        orientation = defaults.string(forKey: Keys.orientation).flatMap(OrientationPreference.init(rawValue:)) ?? .auto
        hideToolbarOnScroll = defaults.object(forKey: Keys.hideToolbarOnScroll) as? Bool ?? true
        alwaysImmersive = defaults.object(forKey: Keys.alwaysImmersive) as? Bool ?? false
        blockTrackers = defaults.object(forKey: Keys.blockTrackers) as? Bool ?? false
        #if DEBUG
        showsMemoryOverlay = defaults.object(forKey: Keys.showsMemoryOverlay) as? Bool ?? false
        #endif
        lastVisitedURL = defaults.string(forKey: Keys.lastVisitedURL).flatMap(URL.init(string:))
    }

    deinit {
        Lifecycle.deinitialized("SettingsViewModel")
    }

    var homepageURL: URL? {
        homepage.isEmpty ? nil : URLResolver.webPageURL(from: homepage)
    }

    var homepageDisplay: String {
        homepageURL?.displayHost ?? "Start Page"
    }
}
