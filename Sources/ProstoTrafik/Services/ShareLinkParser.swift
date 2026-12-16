import Foundation

enum ShareLinkParser {
    enum ParseError: LocalizedError {
        case unsupportedScheme
        case invalidAddress
        case invalidVMess

        var errorDescription: String? {
            switch self {
            case .unsupportedScheme:
                return "Формат ссылки не поддерживается."
            case .invalidAddress:
                return "Не удалось определить адрес сервера."
            case .invalidVMess:
                return "Ссылка VMess повреждена или имеет неверный формат."
            }
        }
    }

    private struct VMessPayload: Decodable {
        let add: String
        let port: String?
        let ps: String?
    }

    static func parse(_ rawValue: String) throws -> ServerProfile {
        let value = rawValue.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty,
              let scheme = URLComponents(string: value)?.scheme?.lowercased() else {
            throw ParseError.unsupportedScheme
        }

        if scheme == "vmess" {
            return try parseVMess(value)
        }

        let components = URLComponents(string: value)
        let proto: ProxyProtocol
        switch scheme {
        case "vless": proto = .vless
        case "trojan": proto = .trojan
        case "ss": proto = .shadowsocks
        case "hysteria2", "hy2": proto = .hysteria2
        case "tuic": proto = .tuic
        case "wireguard", "wg": proto = .wireguard
        case "https", "http":
            let subscriptionName = components?.host?.replacingOccurrences(of: "www.", with: "") ?? "VPN"
            return ServerProfile(name: subscriptionName, protocolType: .subscription, source: value, host: components?.host, port: components?.port)
        default:
            throw ParseError.unsupportedScheme
        }

        guard let host = components?.host, !host.isEmpty else {
            throw ParseError.invalidAddress
        }

        let label = components?.fragment?
            .removingPercentEncoding?
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let displayName = (label?.isEmpty == false ? label : nil) ?? host

        return ServerProfile(
            name: displayName,
            protocolType: proto,
            source: value,
            host: host,
            port: components?.port
        )
    }

    private static func parseVMess(_ value: String) throws -> ServerProfile {
        let encoded = String(value.dropFirst("vmess://".count))
            .components(separatedBy: "#").first?
            .components(separatedBy: "?").first ?? ""
        let normalized = encoded
            .replacingOccurrences(of: "-", with: "+")
            .replacingOccurrences(of: "_", with: "/")
        let padded = normalized + String(repeating: "=", count: (4 - normalized.count % 4) % 4)

        guard let data = Data(base64Encoded: padded),
              let payload = try? JSONDecoder().decode(VMessPayload.self, from: data),
              !payload.add.isEmpty else {
            throw ParseError.invalidVMess
        }

        let port = payload.port.flatMap(Int.init)
        guard let port, (1...65535).contains(port) else {
            throw ParseError.invalidVMess
        }

        let name = payload.ps?.trimmingCharacters(in: .whitespacesAndNewlines)
        return ServerProfile(
            name: (name?.isEmpty == false ? name : nil) ?? payload.add,
            protocolType: .vmess,
            source: value,
            host: payload.add,
            port: port
        )
    }
}
