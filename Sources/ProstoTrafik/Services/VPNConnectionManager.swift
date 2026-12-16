import Foundation
import Combine
import NetworkExtension

@MainActor
final class VPNConnectionManager: ObservableObject {
    @Published private(set) var status: NEVPNStatus = .disconnected

    private var manager: NETunnelProviderManager?
    private var statusObserver: NSObjectProtocol?

    init() {
        statusObserver = NotificationCenter.default.addObserver(
            forName: .NEVPNStatusDidChange,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.refreshStatus()
            }
        }
        Task { await loadStatus() }
    }

    deinit {
        if let statusObserver {
            NotificationCenter.default.removeObserver(statusObserver)
        }
    }

    func connect(config: String) async throws {
        let tunnelManager = try await loadOrCreateManager()
        let tunnelProtocol = NETunnelProviderProtocol()
        tunnelProtocol.providerBundleIdentifier = AppConstants.tunnelBundleIdentifier
        tunnelProtocol.serverAddress = AppConstants.displayName
        tunnelProtocol.providerConfiguration = ["configContent": config]

        tunnelManager.protocolConfiguration = tunnelProtocol
        tunnelManager.localizedDescription = AppConstants.displayName
        tunnelManager.isEnabled = true

        try await save(tunnelManager)
        let savedManager = try await reload(tunnelManager)
        manager = savedManager

        do {
            try savedManager.connection.startVPNTunnel(options: [
                "configContent": config as NSString
            ])
            refreshStatus()
        } catch {
            refreshStatus()
            throw error
        }
    }

    func disconnect() {
        manager?.connection.stopVPNTunnel()
        refreshStatus()
    }

    func loadStatus() async {
        do {
            let tunnelManager = try await loadOrCreateManager()
            manager = tunnelManager
            refreshStatus()
        } catch {
            status = .invalid
            DebugLogger.shared.log(.error, source: "VPN", "Could not load VPN preferences: \(error.localizedDescription)")
        }
    }

    private func loadOrCreateManager() async throws -> NETunnelProviderManager {
        let managers = try await NETunnelProviderManager.loadAllFromPreferences()
        if let existing = managers.first(where: {
            ($0.protocolConfiguration as? NETunnelProviderProtocol)?.providerBundleIdentifier == AppConstants.tunnelBundleIdentifier
        }) {
            return existing
        }
        return NETunnelProviderManager()
    }

    private func reload(_ manager: NETunnelProviderManager) async throws -> NETunnelProviderManager {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<NETunnelProviderManager, Error>) in
            manager.loadFromPreferences { error in
                if let error {
                    continuation.resume(throwing: error)
                } else {
                    continuation.resume(returning: manager)
                }
            }
        }
    }

    private func save(_ manager: NETunnelProviderManager) async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            manager.saveToPreferences { error in
                if let error {
                    continuation.resume(throwing: error)
                } else {
                    continuation.resume(returning: ())
                }
            }
        }
    }

    private func refreshStatus() {
        if let manager {
            status = manager.connection.status
        }
    }
}

private extension NETunnelProviderManager {
    static func loadAllFromPreferences() async throws -> [NETunnelProviderManager] {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<[NETunnelProviderManager], Error>) in
            NETunnelProviderManager.loadAllFromPreferences { managers, error in
                if let error {
                    continuation.resume(throwing: error)
                } else {
                    continuation.resume(returning: managers ?? [])
                }
            }
        }
    }
}
