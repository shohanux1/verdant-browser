import SwiftUI

@main
struct VerdantApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var settings: SettingsViewModel
    @StateObject private var library: LibraryStore
    @StateObject private var store: WebViewStore
    @StateObject private var network = NetworkMonitor()

    init() {
        #if DEBUG
        TestHooks.prepareLaunch()
        #endif
        MemoryBudget.configureURLCache()
        let settings = SettingsViewModel()
        let library = LibraryStore()
        _settings = StateObject(wrappedValue: settings)
        _library = StateObject(wrappedValue: library)
        _store = StateObject(wrappedValue: WebViewStore(settings: settings, library: library))
    }

    var body: some Scene {
        WindowGroup {
            BrowserView(store: store, settings: settings, library: library, network: network)
        }
    }
}
