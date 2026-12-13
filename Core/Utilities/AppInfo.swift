import Foundation

enum AppInfo {
    static var name: String {
        string(for: "CFBundleDisplayName") ?? string(for: "CFBundleName") ?? "Verdant"
    }

    static var version: String {
        string(for: "CFBundleShortVersionString") ?? "1.0"
    }

    static var build: String {
        string(for: "CFBundleVersion") ?? "1"
    }

    private static func string(for key: String) -> String? {
        Bundle.main.object(forInfoDictionaryKey: key) as? String
    }
}
