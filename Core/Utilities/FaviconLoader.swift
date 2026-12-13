import UIKit

/// Fetches a site's icon directly from that site, downsamples it to display size, and
/// caches the small result. Requests are deduplicated and misses are remembered so a
/// site without an icon isn't asked again.
actor FaviconLoader {
    static let shared = FaviconLoader()

    /// Upper bound on downloaded icon data; anything larger isn't an icon.
    static let maxDownloadBytes = 512 * 1024

    private let cache: ImageCache
    private let session: URLSession
    private var inFlight: [String: Task<UIImage?, Never>] = [:]
    private var missingHosts: Set<String> = []

    init(cache: ImageCache = .shared, session: URLSession = .shared) {
        self.cache = cache
        self.session = session
    }

    func icon(for pageURL: URL, pixelSize: Int) async -> UIImage? {
        guard URLResolver.isWebPage(pageURL), let host = pageURL.host?.lowercased(), !missingHosts.contains(host) else {
            return nil
        }
        let key = "\(host)@\(pixelSize)"
        if let cached = cache.image(forKey: key) { return cached }
        if let pending = inFlight[key] { return await pending.value }

        let session = session
        let task = Task { await Self.fetch(host: host, pixelSize: pixelSize, session: session) }
        inFlight[key] = task
        let image = await task.value
        inFlight[key] = nil

        if let image {
            cache.insert(image, forKey: key)
        } else {
            missingHosts.insert(host)
        }
        return image
    }

    func forgetMisses() {
        missingHosts.removeAll()
    }

    private static func fetch(host: String, pixelSize: Int, session: URLSession) async -> UIImage? {
        for path in ["/apple-touch-icon.png", "/favicon.ico"] {
            guard let url = URL(string: "https://\(host)\(path)") else { continue }
            let request = URLRequest(url: url, cachePolicy: .returnCacheDataElseLoad, timeoutInterval: 8)
            do {
                let (data, response) = try await session.data(for: request)
                guard (response as? HTTPURLResponse)?.statusCode == 200,
                      data.count <= maxDownloadBytes,
                      let image = ImageDownsampler.downsample(data, maxPixelSize: pixelSize) else { continue }
                return image
            } catch {
                continue
            }
        }
        return nil
    }
}
