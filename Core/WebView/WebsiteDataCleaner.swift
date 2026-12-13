import WebKit

@MainActor
enum WebsiteDataCleaner {
    struct Selection: Equatable {
        var history = true
        var cache = true
        var cookiesAndSiteData = false

        var isEmpty: Bool { !history && !cache && !cookiesAndSiteData }
    }

    static let cacheTypes: Set<String> = [
        WKWebsiteDataTypeDiskCache,
        WKWebsiteDataTypeMemoryCache,
        WKWebsiteDataTypeFetchCache,
    ]

    /// WebKit data types to remove. "Cookies & Site Data" is everything that isn't cache:
    /// cookies, local/session storage, IndexedDB, service workers and so on.
    static func dataTypes(for selection: Selection) -> Set<String> {
        var types = Set<String>()
        if selection.cache {
            types.formUnion(cacheTypes)
        }
        if selection.cookiesAndSiteData {
            types.formUnion(WKWebsiteDataStore.allWebsiteDataTypes().subtracting(cacheTypes))
        }
        return types
    }

    static func clear(_ selection: Selection, library: LibraryStore, settings: SettingsViewModel) async {
        if selection.history {
            library.clearHistory()
            settings.lastVisitedURL = nil
        }
        let types = dataTypes(for: selection)
        guard !types.isEmpty else { return }
        await WKWebsiteDataStore.default().removeData(ofTypes: types, modifiedSince: .distantPast)
    }
}
