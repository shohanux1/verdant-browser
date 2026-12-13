import Foundation

/// Small JSON documents in Application Support. Encoding and disk writes run on this
/// actor, off the main thread. Reads are synchronous because they happen once at launch
/// and the files are small.
actor JSONFileStore {
    nonisolated let directory: URL

    init(directory: URL) {
        self.directory = directory
    }

    static var defaultDirectory: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return base.appendingPathComponent("Library", isDirectory: true)
    }

    nonisolated func load<T: Decodable>(_ type: T.Type, from fileName: String) -> T? {
        let url = directory.appendingPathComponent(fileName)
        guard FileManager.default.fileExists(atPath: url.path) else { return nil }
        do {
            return try JSONDecoder().decode(type, from: Data(contentsOf: url))
        } catch {
            Log.storage.error("Discarding unreadable \(fileName, privacy: .public): \(error.localizedDescription, privacy: .public)")
            return nil
        }
    }

    func save<T: Encodable & Sendable>(_ value: T, to fileName: String) {
        do {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            let data = try JSONEncoder().encode(value)
            try data.write(to: directory.appendingPathComponent(fileName), options: [.atomic])
        } catch {
            Log.storage.error("Failed to save \(fileName, privacy: .public): \(error.localizedDescription, privacy: .public)")
        }
    }
}
