import Foundation

enum SearchEngine: String, CaseIterable, Identifiable, Codable {
    case duckDuckGo
    case google
    case bing

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .duckDuckGo: "DuckDuckGo"
        case .google: "Google"
        case .bing: "Bing"
        }
    }

    private var endpoint: String {
        switch self {
        case .duckDuckGo: "https://duckduckgo.com/"
        case .google: "https://www.google.com/search"
        case .bing: "https://www.bing.com/search"
        }
    }

    func searchURL(for query: String) -> URL? {
        guard var components = URLComponents(string: endpoint) else { return nil }
        components.queryItems = [URLQueryItem(name: "q", value: query)]
        // URLComponents leaves "+" alone, but servers read it as a space ("c++" → "c  ").
        components.percentEncodedQuery = components.percentEncodedQuery?
            .replacingOccurrences(of: "+", with: "%2B")
        return components.url
    }
}

/// Turns whatever the user typed into something to load.
enum URLResolver {
    enum Resolution: Equatable {
        case web(URL)
        case search(URL)

        var url: URL {
            switch self {
            case .web(let url), .search(let url): url
            }
        }
    }

    /// Schemes that are valid without "//" and are handed to other apps.
    static let externalSchemes: Set<String> = [
        "mailto", "tel", "sms", "facetime", "facetime-audio", "itms-apps", "itms-appss", "maps",
    ]
    /// Schemes WebKit renders itself; anything else goes to another app.
    static let webSchemes: Set<String> = ["http", "https", "about", "data", "blob", "javascript"]
    /// Never accepted from the address bar.
    static let blockedTypedSchemes: Set<String> = ["javascript", "data", "file", "blob"]
    static let appStoreHosts: Set<String> = ["apps.apple.com", "itunes.apple.com"]
    static let directMediaExtensions: Set<String> = ["mp4", "m4v", "mov", "m3u8"]

    static func resolve(_ rawInput: String, searchEngine: SearchEngine) -> Resolution? {
        let input = rawInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !input.isEmpty else { return nil }
        if let url = explicitURL(from: input) ?? hostURL(from: input) {
            return .web(url)
        }
        return searchEngine.searchURL(for: input).map(Resolution.search)
    }

    /// A URL the user typed with an explicit scheme, e.g. `http://example.com` or `mailto:a@b.c`.
    /// An explicit `http://` is respected; only scheme-less input gets upgraded to https.
    static func explicitURL(from input: String) -> URL? {
        guard !input.contains(where: \.isWhitespace) else { return nil }
        let lowered = input.lowercased()

        if let separator = lowered.range(of: "://") {
            let scheme = String(lowered[..<separator.lowerBound])
            guard isValidScheme(scheme), !blockedTypedSchemes.contains(scheme),
                  let url = URL(string: input) else { return nil }
            if scheme == "http" || scheme == "https" {
                guard let host = url.host, !host.isEmpty else { return nil }
            }
            return url
        }

        if let colon = lowered.firstIndex(of: ":") {
            let scheme = String(lowered[..<colon])
            let remainder = lowered[lowered.index(after: colon)...]
            guard externalSchemes.contains(scheme) || scheme == "about", !remainder.isEmpty else { return nil }
            return URL(string: input)
        }
        return nil
    }

    /// Input that looks like a host (`example.com`, `localhost:3000`, `10.0.0.1/admin`).
    /// Public hosts get https://. Loopback, `.local` and IPv4 hosts get http://, because
    /// local dev servers and routers rarely serve TLS and ATS exempts them anyway.
    static func hostURL(from input: String) -> URL? {
        guard !input.contains(where: \.isWhitespace), let host = hostCandidate(in: input) else { return nil }
        let scheme = isLocalHost(host) ? "http" : "https"
        return makeURL("\(scheme)://\(input)")
    }

    /// Like `resolve`, but only accepts http(s) pages. Used for the homepage and favorites.
    static func webPageURL(from rawInput: String) -> URL? {
        let input = rawInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !input.isEmpty else { return nil }
        if let url = explicitURL(from: input) {
            return isWebPage(url) ? url : nil
        }
        return hostURL(from: input)
    }

    static func isWebPage(_ url: URL) -> Bool {
        guard let scheme = url.scheme?.lowercased() else { return false }
        return scheme == "http" || scheme == "https"
    }

    static func isDirectMedia(_ url: URL) -> Bool {
        isWebPage(url) && directMediaExtensions.contains(url.pathExtension.lowercased())
    }

    /// `tel:`, `mailto:`, App Store links and other non-web schemes are opened by iOS.
    static func shouldOpenExternally(_ url: URL) -> Bool {
        guard let scheme = url.scheme?.lowercased() else { return false }
        if !webSchemes.contains(scheme) { return true }
        if let host = url.host?.lowercased(), appStoreHosts.contains(host) { return true }
        return false
    }

    // MARK: - Helpers

    static func hostCandidate(in input: String) -> String? {
        let authority = input.prefix { !"/?#".contains($0) }
        guard !authority.isEmpty, !authority.contains("@") else { return nil }

        var host = authority[...]
        if let colon = authority.lastIndex(of: ":") {
            let port = authority[authority.index(after: colon)...]
            guard !port.isEmpty, port.allSatisfy(\.isASCII), let number = Int(port),
                  (1...65_535).contains(number) else { return nil }
            host = authority[..<colon]
        }

        let lowered = host.lowercased()
        if lowered == "localhost" || isIPv4(lowered) { return lowered }

        let labels = lowered.split(separator: ".", omittingEmptySubsequences: false)
        guard labels.count >= 2, labels.allSatisfy(isValidLabel), let tld = labels.last,
              tld.count >= 2, tld.allSatisfy(\.isLetter) || tld.hasPrefix("xn--") else { return nil }
        return lowered
    }

    static func isLocalHost(_ host: String) -> Bool {
        host == "localhost" || host.hasSuffix(".local") || isIPv4(host)
    }

    static func isIPv4(_ host: String) -> Bool {
        let parts = host.split(separator: ".", omittingEmptySubsequences: false)
        return parts.count == 4 && parts.allSatisfy { part in
            (1...3).contains(part.count) && part.allSatisfy(\.isASCII)
                && Int(part).map { (0...255).contains($0) } == true
        }
    }

    private static func isValidLabel(_ label: Substring) -> Bool {
        guard (1...63).contains(label.count), label.first != "-", label.last != "-" else { return false }
        return label.allSatisfy { $0.isLetter || $0.isNumber || $0 == "-" }
    }

    private static func isValidScheme(_ scheme: String) -> Bool {
        guard let first = scheme.first, first.isASCII, first.isLetter else { return false }
        return scheme.allSatisfy { $0.isASCII && ($0.isLetter || $0.isNumber || "+-.".contains($0)) }
    }

    private static func makeURL(_ string: String) -> URL? {
        if let url = URL(string: string) { return url }
        let allowed = CharacterSet.urlQueryAllowed.union(CharacterSet(charactersIn: "#"))
        return string.addingPercentEncoding(withAllowedCharacters: allowed).flatMap(URL.init(string:))
    }
}

extension URL {
    /// Host without a leading "www.", for compact display.
    var displayHost: String {
        guard let host = host(percentEncoded: false), !host.isEmpty else { return absoluteString }
        return host.hasPrefix("www.") ? String(host.dropFirst(4)) : host
    }
}
