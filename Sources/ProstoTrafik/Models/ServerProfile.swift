import Foundation

enum ProxyProtocol: String, CaseIterable, Identifiable, Codable {
    case vless = "VLESS"
    case vmess = "VMess"
    case trojan = "Trojan"
    case shadowsocks = "Shadowsocks"
    case hysteria2 = "Hysteria2"
    case tuic = "TUIC"
    case wireguard = "WireGuard"
    case subscription = "Subscription"
    case unknown = "Unknown"

    var id: String { rawValue }
}

struct ServerProfile: Identifiable, Hashable, Codable {
    let id: UUID
    var name: String
    var protocolType: ProxyProtocol
    var source: String
    var host: String?
    var port: Int?
    var latencyMilliseconds: Int?

    init(
        id: UUID = UUID(),
        name: String,
        protocolType: ProxyProtocol,
        source: String,
        host: String? = nil,
        port: Int? = nil,
        latencyMilliseconds: Int? = nil
    ) {
        self.id = id
        self.name = name
        self.protocolType = protocolType
        self.source = source
        self.host = host
        self.port = port
        self.latencyMilliseconds = latencyMilliseconds
    }
}
