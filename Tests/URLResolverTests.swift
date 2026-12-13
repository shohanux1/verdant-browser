@testable import Verdant
import XCTest

final class URLResolverTests: XCTestCase {
    private func resolve(_ input: String, _ engine: SearchEngine = .duckDuckGo) -> URLResolver.Resolution? {
        URLResolver.resolve(input, searchEngine: engine)
    }

    func testEmptyAndWhitespaceInputResolvesToNothing() {
        XCTAssertNil(resolve(""))
        XCTAssertNil(resolve("   \n"))
    }

    func testBareDomainGetsHTTPS() {
        XCTAssertEqual(resolve("example.com"), .web(URL(string: "https://example.com")!))
        XCTAssertEqual(resolve("  sub.example.co.uk/path?q=1#top  "), .web(URL(string: "https://sub.example.co.uk/path?q=1#top")!))
    }

    func testExplicitSchemesAreRespected() {
        XCTAssertEqual(resolve("http://example.com"), .web(URL(string: "http://example.com")!))
        XCTAssertEqual(resolve("HTTPS://Example.com/A"), .web(URL(string: "HTTPS://Example.com/A")!))
        XCTAssertEqual(resolve("mailto:hello@example.com"), .web(URL(string: "mailto:hello@example.com")!))
        XCTAssertEqual(resolve("tel:+15551234567"), .web(URL(string: "tel:+15551234567")!))
    }

    func testLocalHostsUseHTTP() {
        XCTAssertEqual(resolve("localhost:3000"), .web(URL(string: "http://localhost:3000")!))
        XCTAssertEqual(resolve("192.168.1.1/admin"), .web(URL(string: "http://192.168.1.1/admin")!))
        XCTAssertEqual(resolve("printer.local"), .web(URL(string: "http://printer.local")!))
    }

    func testNonURLInputBecomesSearch() throws {
        for input in ["hello world", "swift", "3.14", "v1.2.3", "http://", "javascript:alert(1)", "localhost:99999"] {
            guard case .search(let url) = try XCTUnwrap(resolve(input), input) else {
                return XCTFail("\(input) should be a search")
            }
            XCTAssertEqual(url.host, "duckduckgo.com", input)
        }
    }

    func testSearchQueryIsEncodedForEachEngine() throws {
        let queries = [
            SearchEngine.duckDuckGo: "https://duckduckgo.com/?q=c%2B%2B%20tips",
            .google: "https://www.google.com/search?q=c%2B%2B%20tips",
            .bing: "https://www.bing.com/search?q=c%2B%2B%20tips",
        ]
        for (engine, expected) in queries {
            XCTAssertEqual(resolve("c++ tips", engine), .search(URL(string: expected)!))
        }
    }

    func testHostDetection() {
        XCTAssertEqual(URLResolver.hostCandidate(in: "Example.COM:8080/x"), "example.com")
        XCTAssertNil(URLResolver.hostCandidate(in: "-bad.com"))
        XCTAssertNil(URLResolver.hostCandidate(in: "user@example.com"))
        XCTAssertTrue(URLResolver.isIPv4("10.0.0.255"))
        XCTAssertFalse(URLResolver.isIPv4("10.0.0.256"))
    }

    func testWebPageURLRejectsNonWebSchemesAndSearches() {
        XCTAssertEqual(URLResolver.webPageURL(from: "example.com"), URL(string: "https://example.com"))
        XCTAssertNil(URLResolver.webPageURL(from: "mailto:a@b.co"))
        XCTAssertNil(URLResolver.webPageURL(from: "not a url"))
    }

    func testMediaAndExternalDetection() {
        XCTAssertTrue(URLResolver.isDirectMedia(URL(string: "https://cdn.example.com/clip.MP4")!))
        XCTAssertTrue(URLResolver.isDirectMedia(URL(string: "https://cdn.example.com/live.m3u8?token=1")!))
        XCTAssertFalse(URLResolver.isDirectMedia(URL(string: "https://example.com/watch")!))

        XCTAssertTrue(URLResolver.shouldOpenExternally(URL(string: "tel:123")!))
        XCTAssertTrue(URLResolver.shouldOpenExternally(URL(string: "https://apps.apple.com/app/id1")!))
        XCTAssertFalse(URLResolver.shouldOpenExternally(URL(string: "https://example.com")!))
        XCTAssertFalse(URLResolver.shouldOpenExternally(URL(string: "about:blank")!))
    }
}
