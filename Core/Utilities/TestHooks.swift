#if DEBUG
import Foundation
import SwiftUI

/// Launch arguments used by the UI and benchmark tests. Compiled into Debug builds only.
enum TestHooks {
    /// Starts from a clean slate: settings, history and favorites are erased before launch.
    static let resetStateArgument = "-VerdantResetState"
    /// Shows an invisible element whose accessibility value is the app's footprint in bytes.
    static let memoryProbeArgument = "-VerdantMemoryProbe"

    static var isResettingState: Bool { ProcessInfo.processInfo.arguments.contains(resetStateArgument) }
    static var showsMemoryProbe: Bool { ProcessInfo.processInfo.arguments.contains(memoryProbeArgument) }

    static func prepareLaunch() {
        guard isResettingState else { return }
        if let domain = Bundle.main.bundleIdentifier {
            UserDefaults.standard.removePersistentDomain(forName: domain)
        }
        try? FileManager.default.removeItem(at: JSONFileStore.defaultDirectory)
    }
}

/// Read by UI tests via its accessibility value (bytes). Refreshes twice a second.
struct MemoryProbe: View {
    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.5)) { _ in
            Color.clear
                .frame(width: 1, height: 1)
                .accessibilityElement()
                .accessibilityIdentifier("memory-probe")
                .accessibilityValue(String(MemoryFootprint.current() ?? 0))
        }
        .allowsHitTesting(false)
    }
}
#endif
