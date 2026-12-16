import Foundation
import NetworkExtension

final class PacketTunnelProvider: NEPacketTunnelProvider {
    private var core: TunnelCore?

    override func startTunnel(options: [String: NSObject]?, completionHandler: @escaping (Error?) -> Void) {
        let savedConfiguration = (protocolConfiguration as? NETunnelProviderProtocol)?
            .providerConfiguration?["configContent"] as? String
        let config = options?["configContent"] as? String ?? savedConfiguration
        guard let config,
              !config.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            completionHandler(TunnelProviderError.missingSingBoxConfig)
            return
        }

        #if canImport(Libbox)
        do {
            let runtime = LibboxTunnelCore(provider: self, configContent: config)
            try runtime.start()
            core = runtime
            completionHandler(nil)
        } catch {
            completionHandler(error)
        }
        #else
        completionHandler(TunnelProviderError.libboxNotLinked)
        #endif
    }

    override func stopTunnel(with reason: NEProviderStopReason, completionHandler: @escaping () -> Void) {
        core?.stop()
        core = nil
        completionHandler()
    }

    override func sleep(completionHandler: @escaping () -> Void) {
        core?.sleep()
        completionHandler()
    }

    override func wake() {
        core?.wake()
    }

    func applyTunnelNetworkSettings(_ settings: NEPacketTunnelNetworkSettings?) throws {
        let semaphore = DispatchSemaphore(value: 0)
        var result: Error?
        setTunnelNetworkSettings(settings) { error in
            result = error
            semaphore.signal()
        }
        semaphore.wait()
        if let result { throw result }
    }
}

enum TunnelProviderError: LocalizedError {
    case missingSingBoxConfig
    case libboxNotLinked

    var errorDescription: String? {
        switch self {
        case .missingSingBoxConfig: return "Missing sing-box configuration."
        case .libboxNotLinked: return "Libbox framework is not linked into this build."
        }
    }
}

protocol TunnelCore {
    func start() throws
    func stop()
    func sleep()
    func wake()
}

extension TunnelCore {
    func sleep() {}
    func wake() {}
}
