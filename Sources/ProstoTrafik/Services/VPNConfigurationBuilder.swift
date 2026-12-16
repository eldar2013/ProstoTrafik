import Foundation

enum VPNConfigurationBuilder {
    enum BuildError: LocalizedError {
        case unsupportedProtocol(String)
        case invalidLink
        case missingCredential(String)
        case invalidShadowsocks

        var errorDescription: String? {
            switch self {
            case .unsupportedProtocol(let name):
                return "Преобразование протокола \(name) пока не реализовано."
            case .invalidLink:
                return "Ссылка сервера имеет неверный формат."
            case .missingCredential(let value):
                return "В ссылке отсутствует обязательное поле: \(value)."
            case .invalidShadowsocks:
                return "Не удалось разобрать учётные данные Shadowsocks."
            }
        }
    }

    static func makeConfig(for profile: ServerProfile) throws -> String {
        let outbound = try makeOutbound(for: profile)
        let config: [String: Any] = [
            "log": ["level": "warn"],
            "dns": [
                "servers": [
                    ["tag": "remote-dns", "address": "tls://1.1.1.1"],
                    ["tag": "local-dns", "address": "local"]
                ],
                "final": "remote-dns",
                "strategy": "prefer_ipv4"
            ],
            "inbounds": [
                [
                    "type": "tun",
                    "tag": "tun-in",
                    "address": ["172.19.0.1/30", "fdfe:dcba:9876::1/126"],
                    "auto_route": true,
                    "strict_route": true,
                    "stack": "mixed",
                    "sniff": true
                ]
            ],
            "outbounds": [
                outbound,
                ["type": "direct", "tag": "direct"],
                ["type": "block", "tag": "block"]
            ],
            "route": [
                "auto_detect_interface": true,
                "final": "proxy",
                "rules": [
                    ["protocol": "dns", "action": "hijack-dns"]
                ]
            ]
        ]

        let data = try JSONSerialization.data(withJSONObject: config, options: [.prettyPrinted, .sortedKeys])
        guard let result = String(data: data, encoding: .utf8) else {
            throw BuildError.invalidLink
        }
        return result
    }

    private static func makeOutbound(for profile: ServerProfile) throws -> [String: Any] {
        guard let components = URLComponents(string: profile.source),
              let scheme = components.scheme?.lowercased() else {
            throw BuildError.invalidLink
        }

        if scheme == "vmess" {
            return try makeVMessOutbound(profile.source)
        }

        guard let host = components.host, !host.isEmpty else {
            throw BuildError.invalidLink
        }
        let port = components.port ?? profile.port ?? 443
        guard (1...65535).contains(port) else { throw BuildError.invalidLink }
        let query = queryValues(components)

        switch scheme {
        case "vless":
            let uuid = components.user?.removingPercentEncoding ?? components.user ?? ""
            guard !uuid.isEmpty else { throw BuildError.missingCredential("UUID") }
            var result: [String: Any] = [
                "type": "vless", "tag": "proxy", "server": host,
                "server_port": port, "uuid": uuid
            ]
            if let flow = query["flow"], !flow.isEmpty { result["flow"] = flow }
            addTLS(to: &result, query: query, host: host, enabled: true)
            addTransport(to: &result, query: query)
            return result

        case "trojan":
            let password = components.user?.removingPercentEncoding ?? components.user ?? ""
            guard !password.isEmpty else { throw BuildError.missingCredential("пароль Trojan") }
            var result: [String: Any] = [
                "type": "trojan", "tag": "proxy", "server": host,
                "server_port": port, "password": password
            ]
            addTLS(to: &result, query: query, host: host, enabled: true)
            addTransport(to: &result, query: query)
            return result

        case "ss":
            let credentials = try shadowsocksCredentials(components)
            return [
                "type": "shadowsocks", "tag": "proxy", "server": host,
                "server_port": port, "method": credentials.method,
                "password": credentials.password
            ]

        case "hysteria2", "hy2":
            let password = components.user?.removingPercentEncoding ?? components.user ?? ""
            guard !password.isEmpty else { throw BuildError.missingCredential("пароль Hysteria2") }
            var result: [String: Any] = [
                "type": "hysteria2", "tag": "proxy", "server": host,
                "server_port": port, "password": password
            ]
            addTLS(to: &result, query: query, host: host, enabled: true)
            if let obfs = query["obfs"], !obfs.isEmpty {
                var obfsConfig: [String: Any] = ["type": obfs]
                if let obfsPassword = query["obfs-password"] ?? query["obfs_password"] {
                    obfsConfig["password"] = obfsPassword
                }
                result["obfs"] = obfsConfig
            }
            if let up = Int(query["upmbps"] ?? ""), up > 0 { result["up_mbps"] = up }
            if let down = Int(query["downmbps"] ?? ""), down > 0 { result["down_mbps"] = down }
            return result

        case "tuic":
            let uuid = components.user?.removingPercentEncoding ?? components.user ?? ""
            let password = components.password?.removingPercentEncoding ?? components.password ?? ""
            guard !uuid.isEmpty else { throw BuildError.missingCredential("UUID TUIC") }
            guard !password.isEmpty else { throw BuildError.missingCredential("пароль TUIC") }
            var result: [String: Any] = [
                "type": "tuic", "tag": "proxy", "server": host,
                "server_port": port, "uuid": uuid, "password": password,
                "congestion_control": query["congestion_control"] ?? "bbr",
                "udp_relay_mode": query["udp_relay_mode"] ?? "native"
            ]
            addTLS(to: &result, query: query, host: host, enabled: true)
            return result

        case "wireguard", "wg":
            let privateKey = components.user?.removingPercentEncoding ?? components.user ?? query["privatekey"] ?? query["private_key"] ?? ""
            let publicKey = query["publickey"] ?? query["public_key"] ?? query["peer_public_key"] ?? ""
            let localAddress = query["address"] ?? query["local_address"] ?? ""
            guard !privateKey.isEmpty else { throw BuildError.missingCredential("WireGuard private key") }
            guard !publicKey.isEmpty else { throw BuildError.missingCredential("WireGuard peer public key") }
            guard !localAddress.isEmpty else { throw BuildError.missingCredential("WireGuard local address") }
            var result: [String: Any] = [
                "type": "wireguard", "tag": "proxy", "server": host,
                "server_port": port, "private_key": privateKey,
                "peer_public_key": publicKey,
                "local_address": localAddress.split(separator: ",").map { String($0).trimmingCharacters(in: .whitespaces) }
            ]
            if let presharedKey = query["presharedkey"] ?? query["pre_shared_key"], !presharedKey.isEmpty {
                result["pre_shared_key"] = presharedKey
            }
            if let mtu = Int(query["mtu"] ?? ""), mtu >= 576 {
                result["mtu"] = mtu
            }
            return result

        default:
            throw BuildError.unsupportedProtocol(profile.protocolType.rawValue)
        }
    }

    private static func makeVMessOutbound(_ source: String) throws -> [String: Any] {
        let encoded = String(source.dropFirst("vmess://".count))
            .components(separatedBy: "#").first?
            .components(separatedBy: "?").first ?? ""
        let normalized = encoded.replacingOccurrences(of: "-", with: "+").replacingOccurrences(of: "_", with: "/")
        let padded = normalized + String(repeating: "=", count: (4 - normalized.count % 4) % 4)
        guard let data = Data(base64Encoded: padded),
              let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let host = object["add"] as? String, !host.isEmpty,
              let portValue = object["port"] as? String,
              let port = Int(portValue), (1...65535).contains(port),
              let uuid = object["id"] as? String, !uuid.isEmpty else {
            throw BuildError.invalidLink
        }

        let security = (object["scy"] as? String).flatMap { $0.isEmpty ? nil : $0 } ?? "auto"
        var result: [String: Any] = [
            "type": "vmess", "tag": "proxy", "server": host,
            "server_port": port, "uuid": uuid, "security": security
        ]
        if let tls = object["tls"] as? String, tls.lowercased() == "tls" {
            result["tls"] = [
                "enabled": true,
                "server_name": (object["sni"] as? String).flatMap { $0.isEmpty ? nil : $0 } ?? host
            ]
        }
        let network = (object["net"] as? String ?? "").lowercased()
        if network == "ws" {
            var headers: [String: String] = [:]
            if let hostHeader = object["host"] as? String, !hostHeader.isEmpty {
                headers["Host"] = hostHeader
            }
            var ws: [String: Any] = ["type": "ws", "path": object["path"] as? String ?? "/"]
            if !headers.isEmpty { ws["headers"] = headers }
            result["transport"] = ws
        } else if network == "grpc" {
            result["transport"] = ["type": "grpc", "service_name": object["path"] as? String ?? ""]
        }
        return result
    }

    private static func addTLS(to outbound: inout [String: Any], query: [String: String], host: String, enabled: Bool) {
        let security = (query["security"] ?? "").lowercased()
        let explicitlyDisabled = security == "none" || security == "false"
        guard enabled && !explicitlyDisabled else { return }
        let serverName = query["sni"] ?? query["servername"] ?? query["server_name"] ?? host
        var tls: [String: Any] = [
            "enabled": true,
            "server_name": serverName
        ]
        if query["allowinsecure"] == "1" || query["insecure"] == "1" {
            tls["insecure"] = true
        }
        if let fingerprint = query["fp"], !fingerprint.isEmpty {
            tls["utls"] = ["enabled": true, "fingerprint": fingerprint]
        }
        if security == "reality",
           let publicKey = query["pbk"] ?? query["publickey"],
           !publicKey.isEmpty {
            tls["reality"] = [
                "enabled": true,
                "public_key": publicKey,
                "short_id": query["sid"] ?? query["shortid"] ?? ""
            ]
        }
        outbound["tls"] = tls
    }

    private static func addTransport(to outbound: inout [String: Any], query: [String: String]) {
        guard let type = query["type"]?.lowercased(), !type.isEmpty else { return }
        switch type {
        case "ws":
            var headers: [String: String] = [:]
            if let host = query["host"], !host.isEmpty { headers["Host"] = host }
            var transport: [String: Any] = ["type": "ws", "path": query["path"] ?? "/"]
            if !headers.isEmpty { transport["headers"] = headers }
            outbound["transport"] = transport
        case "grpc":
            outbound["transport"] = ["type": "grpc", "service_name": query["serviceName"] ?? query["servicename"] ?? ""]
        case "httpupgrade":
            outbound["transport"] = ["type": "httpupgrade", "path": query["path"] ?? "/"]
        default:
            break
        }
    }

    private static func queryValues(_ components: URLComponents) -> [String: String] {
        var values: [String: String] = [:]
        for item in components.queryItems ?? [] {
            if let value = item.value {
                values[item.name.lowercased()] = value
            }
        }
        return values
    }

    private static func shadowsocksCredentials(_ components: URLComponents) throws -> (method: String, password: String) {
        let userInfo = components.percentEncodedUser ?? components.user ?? ""
        let decoded = userInfo.removingPercentEncoding ?? userInfo
        let candidate: String
        if decoded.contains(":") {
            candidate = decoded
        } else if let data = Data(base64Encoded: decoded + String(repeating: "=", count: (4 - decoded.count % 4) % 4)),
                  let value = String(data: data, encoding: .utf8) {
            candidate = value
        } else {
            throw BuildError.invalidShadowsocks
        }
        let parts = candidate.split(separator: ":", maxSplits: 1).map(String.init)
        guard parts.count == 2, !parts[0].isEmpty, !parts[1].isEmpty else {
            throw BuildError.invalidShadowsocks
        }
        return (parts[0], parts[1])
    }
}
