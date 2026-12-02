import Foundation

enum ShareLinkParser {
    enum ParseError: LocalizedError {
        case unsupportedScheme
        case invalidAddress

        var errorDescription: String? {
            switch self {
            case .unsupportedScheme:
                return "This link format is not supported."
            case .invalidAddress:
                return "The server address in this link is invalid."
            }
        }
    }

    static func parse(_ rawValue: String) throws -> ServerProfile {
        let value = rawValue.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let components = URLComponents(string: value),
              let scheme = components.scheme?.lowercased() else {
            throw ParseError.unsupportedScheme
        }

        let proto: ProxyProtocol
        switch scheme {
        case "vless": proto = .vless
        case "vmess": proto = .vmess
        case "trojan": proto = .trojan
        case "ss": proto = .shadowsocks
        case "hysteria2", "hy2": proto = .hysteria2
        case "tuic": proto = .tuic
        case "wireguard", "wg": proto = .wireguard
        case "https", "http":
            return ServerProfile(name: "Subscription", protocolType: .subscription, source: value)
        default:
            throw ParseError.unsupportedScheme
        }

        guard let host = components.host, !host.isEmpty else {
            throw ParseError.invalidAddress
        }

        let label = components.fragment?
            .removingPercentEncoding?
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let displayName = (label?.isEmpty == false ? label : nil) ?? host

        return ServerProfile(
            name: displayName,
            protocolType: proto,
            source: value,
            host: host,
            port: components.port
        )
    }
}
