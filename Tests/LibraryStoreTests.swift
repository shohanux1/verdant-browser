@testable import Verdant
import XCTest

@MainActor
final class LibraryStoreTests: XCTestCase {
    private var directory: URL!
    private var suiteName = ""
    private var defaults: UserDefaults!

    override func setUp() async throws {
        directory = FileManager.default.temporaryDirectory.appendingPathComponent("verdant-tests-\(UUID().uuidString)")
        suiteName = "verdant.tests.\(UUID().uuidString)"
        defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
    }

    override func tearDown() async throws {
        try? FileManager.default.removeItem(at: directory)
        defaults.removePersistentDomain(forName: suiteName)
    }

    private func makeStore() -> LibraryStore {
        LibraryStore(directory: directory, legacyDefaults: defaults)
    }

    func testFavoritesCodableRoundTrip() throws {
        let favorites = [
            Favorite(title: "Swift", url: try XCTUnwrap(URL(string: "https://swift.org"))),
            Favorite(title: "Ünïcode ✓", url: try XCTUnwrap(URL(string: "https://example.com/a?b=c"))),
        ]
        let decoded = try JSONDecoder().decode([Favorite].self, from: JSONEncoder().encode(favorites))
        XCTAssertEqual(decoded, favorites)
    }

    func testFavoritesPersistToJSONFile() async throws {
        let store = makeStore()
        XCTAssertEqual(store.favorites, Favorite.defaults)
        let url = try XCTUnwrap(URL(string: "https://swift.org"))
        store.addFavorite(title: "  ", url: url)
        store.addFavorite(title: "Duplicate", url: url)
        await store.flush()

        XCTAssertTrue(FileManager.default.fileExists(atPath: directory.appendingPathComponent(LibraryStore.Files.favorites).path))
        let reloaded = makeStore()
        XCTAssertEqual(reloaded.favorites.filter { $0.url == url }.count, 1)
        XCTAssertEqual(reloaded.favorites.last?.title, "swift.org", "Blank titles fall back to the host")
    }

    func testHistoryIsCappedAndPersisted() async throws {
        let store = makeStore()
        let start = Date(timeIntervalSince1970: 0)
        for index in 0..<(LibraryStore.historyLimit + 25) {
            store.recordVisit(url: try XCTUnwrap(URL(string: "https://example.com/\(index)")), title: "Page \(index)",
                              at: start.addingTimeInterval(Double(index)))
        }
        XCTAssertEqual(store.history.count, LibraryStore.historyLimit)
        XCTAssertEqual(store.history.first?.title, "Page \(LibraryStore.historyLimit + 24)", "Newest first")
        await store.flush()

        let reloaded = makeStore()
        XCTAssertEqual(reloaded.history.count, LibraryStore.historyLimit)
        XCTAssertEqual(reloaded.history, store.history)
    }

    func testRevisitMovesEntryToTopWithoutDuplicating() throws {
        let store = makeStore()
        let first = try XCTUnwrap(URL(string: "https://a.com"))
        let second = try XCTUnwrap(URL(string: "https://b.com"))
        store.recordVisit(url: first, title: "A")
        store.recordVisit(url: second, title: "B")
        store.recordVisit(url: first, title: "A again")
        XCTAssertEqual(store.history.map(\.url), [first, second])
        XCTAssertEqual(store.history.first?.title, "A again")

        store.updateTitle("Renamed", for: second)
        XCTAssertEqual(store.history.last?.title, "Renamed")
    }

    func testLegacyUserDefaultsDataIsMigratedAndRemoved() async throws {
        let legacy = [Favorite(title: "Legacy", url: try XCTUnwrap(URL(string: "https://legacy.example")))]
        defaults.set(try JSONEncoder().encode(legacy), forKey: LibraryStore.LegacyKeys.favorites)

        let store = makeStore()
        XCTAssertEqual(store.favorites, legacy)
        XCTAssertNil(defaults.data(forKey: LibraryStore.LegacyKeys.favorites))
        await store.flush()
        XCTAssertEqual(makeStore().favorites, legacy)
    }

    func testSuggestionsMatchAndDeduplicate() throws {
        let store = makeStore()
        let homepage = try XCTUnwrap(URL(string: "https://home.example"))
        store.recordVisit(url: try XCTUnwrap(URL(string: "https://www.wikipedia.org")), title: "Wikipedia again")
        let all = store.suggestions(matching: "", homepage: homepage, limit: 50)
        XCTAssertEqual(all.first?.source, .homepage)
        XCTAssertEqual(Set(all.map(\.id)).count, all.count, "No duplicate URLs")

        let wiki = store.suggestions(matching: "WIKI", homepage: homepage)
        XCTAssertEqual(wiki.map(\.source), [.favorite], "Favorite wins over the same URL in history")
        XCTAssertLessThanOrEqual(store.suggestions(matching: "", homepage: homepage, limit: 2).count, 2)
    }
}
