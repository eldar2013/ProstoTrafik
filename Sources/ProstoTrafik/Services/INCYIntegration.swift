import Foundation

/// Deep-link integration with the third-party INCY VPN client.
/// INCY owns the VPN tunnel; ProstoTrafik only hands off profiles and requests connection.
enum INCYIntegration {
    static func importURL(for profileLink: String) -> URL? {
        makeURL(host: "import", payload: profileLink)
    }

    static var connectURL: URL? {
        URL(string: "incy://connect")
    }

    private static func makeURL(host: String, payload: String) -> URL? {
        let allowed = CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-._~")
        guard let encoded = payload.addingPercentEncoding(withAllowedCharacters: allowed) else {
            return nil
        }

        var components = URLComponents()
        components.scheme = "incy"
        components.host = host
        components.percentEncodedPath = "/" + encoded
        return components.url
    }
}
