import Foundation
import Network

/// Publishes whether the device currently has a usable network path.
@MainActor
final class NetworkMonitor: ObservableObject {
    @Published private(set) var isConnected = true

    private let monitor = NWPathMonitor()
    private let queue = DispatchQueue(label: "com.yourname.verdant.network-monitor")

    init() {
        monitor.pathUpdateHandler = { @Sendable [weak self] path in
            let connected = path.status == .satisfied
            Task { @MainActor [weak self] in
                guard let self, self.isConnected != connected else { return }
                self.isConnected = connected
            }
        }
        monitor.start(queue: queue)
    }

    deinit {
        monitor.cancel()
        Lifecycle.deinitialized("NetworkMonitor")
    }
}
