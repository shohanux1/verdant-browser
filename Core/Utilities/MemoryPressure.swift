import Darwin
import Foundation

/// Process memory as the system accounts for it (what Xcode's memory gauge shows).
enum MemoryFootprint {
    static func current() -> UInt64? {
        var info = task_vm_info_data_t()
        var count = mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.size / MemoryLayout<integer_t>.size)
        let result = withUnsafeMutablePointer(to: &info) { pointer in
            pointer.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &count)
            }
        }
        return result == KERN_SUCCESS ? info.phys_footprint : nil
    }

    static func formatted(_ bytes: UInt64) -> String {
        ByteCountFormatter.string(fromByteCount: Int64(bytes), countStyle: .memory)
    }
}

/// App-wide cache limits and the response to memory warnings.
enum MemoryBudget {
    static let urlCacheMemory = 8 * 1024 * 1024
    static let urlCacheDisk = 50 * 1024 * 1024

    /// Caps the shared URL cache used by app-side requests (favicons). WKWebView keeps its
    /// own cache in the WebKit networking process and is unaffected.
    static func configureURLCache() {
        URLCache.shared = URLCache(memoryCapacity: urlCacheMemory, diskCapacity: urlCacheDisk, directory: nil)
    }

    /// Drops everything that can be rebuilt on demand.
    static func purgeCaches() {
        ImageCache.shared.removeAll()
        let cache = URLCache.shared
        let capacity = cache.memoryCapacity
        cache.memoryCapacity = 0
        cache.memoryCapacity = capacity
        Task { await FaviconLoader.shared.forgetMisses() }
    }
}

/// DEBUG-only lifecycle logging, used to confirm objects are released.
enum Lifecycle {
    static func deinitialized(_ name: StaticString) {
        #if DEBUG
        Log.lifecycle.debug("deinit \(name, privacy: .public)")
        #endif
    }
}
