import WebKit

/// Optional tracker blocking with a WKContentRuleList. The list is compiled once, stored
/// by WKContentRuleListStore on disk, and looked up from there on later launches.
@MainActor
enum ContentBlocker {
    /// Bump the version whenever `trackerDomains` changes so the list recompiles.
    static let identifier = "verdant-trackers-v1"

    /// Third-party requests to these domains are blocked. Visiting them directly still works.
    static let trackerDomains = [
        "doubleclick.net", "googlesyndication.com", "google-analytics.com", "googletagmanager.com",
        "googleadservices.com", "adservice.google.com", "connect.facebook.net", "scorecardresearch.com",
        "quantserve.com", "taboola.com", "outbrain.com", "criteo.com", "criteo.net", "adnxs.com",
        "amazon-adsystem.com", "hotjar.com", "mixpanel.com", "segment.io",
    ]

    private static var compiled: WKContentRuleList?

    static var encodedRules: String {
        let rules = trackerDomains.map { domain in
            [
                "trigger": [
                    "url-filter": NSRegularExpression.escapedPattern(for: domain),
                    "load-type": ["third-party"],
                ] as [String: Any],
                "action": ["type": "block"],
            ]
        }
        guard let data = try? JSONSerialization.data(withJSONObject: rules),
              let json = String(data: data, encoding: .utf8) else { return "[]" }
        return json
    }

    static func ruleList() async -> WKContentRuleList? {
        if let compiled { return compiled }
        let store: WKContentRuleListStore? = WKContentRuleListStore.default()
        guard let store else { return nil }

        let stored: WKContentRuleList? = await withCheckedContinuation { continuation in
            store.lookUpContentRuleList(forIdentifier: identifier) { list, _ in
                continuation.resume(returning: list)
            }
        }
        if let stored {
            compiled = stored
            return stored
        }

        let fresh: WKContentRuleList? = await withCheckedContinuation { continuation in
            store.compileContentRuleList(forIdentifier: identifier, encodedContentRuleList: encodedRules) { list, error in
                if let error {
                    Log.web.error("Tracker rules failed to compile: \(error.localizedDescription, privacy: .public)")
                }
                continuation.resume(returning: list)
            }
        }
        compiled = fresh
        return fresh
    }
}
