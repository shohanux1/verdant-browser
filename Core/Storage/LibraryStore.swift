import Foundation

struct Favorite: Codable, Identifiable, Hashable, Sendable {
    let id: UUID
    var title: String
    var url: URL

    init(id: UUID = UUID(), title: String, url: URL) {
        self.id = id
        self.title = title
        self.url = url
    }

    static let defaults: [Favorite] = [
        ("Wikipedia", "https://www.wikipedia.org"),
        ("YouTube", "https://m.youtube.com"),
        ("GitHub", "https://github.com"),
        ("Apple", "https://www.apple.com"),
    ].compactMap { title, address in
        URL(string: address).map { Favorite(title: title, url: $0) }
    }
}

struct HistoryEntry: Codable, Identifiable, Hashable, Sendable {
    let id: UUID
    var title: String
    let url: URL
    var visitedAt: Date

    init(id: UUID = UUID(), title: String, url: URL, visitedAt: Date = Date()) {
        self.id = id
        self.title = title
        self.url = url
        self.visitedAt = visitedAt
    }
}

struct Suggestion: Identifiable, Hashable {
    enum Source: Hashable {
        case homepage
        case favorite
        case history

        var symbolName: String {
            switch self {
            case .homepage: "house"
            case .favorite: "star"
            case .history: "clock"
            }
        }
    }

    let title: String
    let url: URL
    let source: Source

    var id: String { url.absoluteString }
}

/// Favorites and browsing history, persisted as JSON files in Application Support.
///
/// Changes are coalesced and written off the main thread by `JSONFileStore`, so a burst of
/// visits or title updates costs one write. UserDefaults is no longer used for this data;
/// anything left there by earlier builds is migrated once and removed.
@MainActor
final class LibraryStore: ObservableObject {
    static let historyLimit = 500
    /// Delay that batches rapid changes (e.g. a page load followed by its title update).
    static let writeDelay: UInt64 = 300_000_000

    enum Files {
        static let favorites = "favorites.json"
        static let history = "history.json"
    }

    enum LegacyKeys {
        static let favorites = "library.favorites"
        static let history = "library.history"
    }

    @Published private(set) var favorites: [Favorite] {
        didSet { markDirty(Files.favorites) }
    }

    @Published private(set) var history: [HistoryEntry] {
        didSet { markDirty(Files.history) }
    }

    private let files: JSONFileStore
    private var dirtyFiles: Set<String> = []
    private var pendingWrite: Task<Void, Never>?

    init(directory: URL = JSONFileStore.defaultDirectory, legacyDefaults: UserDefaults = .standard) {
        files = JSONFileStore(directory: directory)
        let legacyFavorites = Self.takeLegacy([Favorite].self, forKey: LegacyKeys.favorites, from: legacyDefaults)
        let legacyHistory = Self.takeLegacy([HistoryEntry].self, forKey: LegacyKeys.history, from: legacyDefaults)
        favorites = files.load([Favorite].self, from: Files.favorites) ?? legacyFavorites ?? Favorite.defaults
        history = Array((files.load([HistoryEntry].self, from: Files.history) ?? legacyHistory ?? []).prefix(Self.historyLimit))
        if legacyFavorites != nil { markDirty(Files.favorites) }
        if legacyHistory != nil { markDirty(Files.history) }
    }

    deinit {
        Lifecycle.deinitialized("LibraryStore")
    }

    // MARK: Favorites

    func isFavorite(_ url: URL) -> Bool {
        favorites.contains { $0.url == url }
    }

    func addFavorite(title: String, url: URL) {
        guard !isFavorite(url) else { return }
        favorites.append(Favorite(title: Self.cleanTitle(title, for: url), url: url))
    }

    func updateFavorite(_ favorite: Favorite) {
        guard let index = favorites.firstIndex(where: { $0.id == favorite.id }) else { return }
        var updated = favorite
        updated.title = Self.cleanTitle(favorite.title, for: favorite.url)
        favorites[index] = updated
    }

    func removeFavorite(id: Favorite.ID) {
        favorites.removeAll { $0.id == id }
    }

    func toggleFavorite(url: URL, title: String?) {
        if isFavorite(url) {
            favorites.removeAll { $0.url == url }
        } else {
            addFavorite(title: title ?? "", url: url)
        }
    }

    // MARK: History

    func recordVisit(url: URL, title: String?, at date: Date = Date()) {
        var entries = history.filter { $0.url != url }
        entries.insert(HistoryEntry(title: Self.cleanTitle(title, for: url), url: url, visitedAt: date), at: 0)
        history = Array(entries.prefix(Self.historyLimit))
    }

    /// Pages often set their title after loading finishes.
    func updateTitle(_ title: String, for url: URL) {
        let cleaned = Self.cleanTitle(title, for: url)
        guard let index = history.firstIndex(where: { $0.url == url }),
              history[index].title != cleaned else { return }
        history[index].title = cleaned
    }

    func clearHistory() {
        history = []
    }

    // MARK: Suggestions

    func suggestions(matching query: String, homepage: URL?, limit: Int = 6) -> [Suggestion] {
        let needle = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        var seen = Set<String>()
        var results: [Suggestion] = []

        func consider(_ title: String, _ url: URL, _ source: Suggestion.Source) {
            let key = url.absoluteString
            guard results.count < limit, !seen.contains(key) else { return }
            guard needle.isEmpty || title.lowercased().contains(needle) || key.lowercased().contains(needle) else { return }
            seen.insert(key)
            results.append(Suggestion(title: title, url: url, source: source))
        }

        if let homepage { consider("Homepage", homepage, .homepage) }
        favorites.forEach { consider($0.title, $0.url, .favorite) }
        history.forEach { consider($0.title, $0.url, .history) }
        return results
    }

    // MARK: Persistence

    static func cleanTitle(_ title: String?, for url: URL) -> String {
        let trimmed = title?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return trimmed.isEmpty ? url.displayHost : trimmed
    }

    /// Writes any pending changes now. Call when the app moves to the background.
    func flush() async {
        while let write = pendingWrite {
            write.cancel()  // Skips the batching delay; the write itself still runs.
            await write.value
        }
    }

    private func markDirty(_ file: String) {
        dirtyFiles.insert(file)
        guard pendingWrite == nil else { return }
        pendingWrite = Task { [weak self] in
            try? await Task.sleep(nanoseconds: Self.writeDelay)
            await self?.writeDirtyFiles()
        }
    }

    private func writeDirtyFiles() async {
        let dirty = dirtyFiles
        dirtyFiles.removeAll()
        // Value-type snapshots; encoding and disk I/O happen on the file actor.
        if dirty.contains(Files.favorites) { await files.save(favorites, to: Files.favorites) }
        if dirty.contains(Files.history) { await files.save(history, to: Files.history) }
        pendingWrite = nil
        if let next = dirtyFiles.first { markDirty(next) }
    }

    private static func takeLegacy<T: Decodable>(_ type: T.Type, forKey key: String, from defaults: UserDefaults) -> T? {
        guard let data = defaults.data(forKey: key) else { return nil }
        defaults.removeObject(forKey: key)
        return try? JSONDecoder().decode(type, from: data)
    }
}
