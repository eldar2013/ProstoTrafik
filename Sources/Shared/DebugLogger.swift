import Foundation

enum LogLevel: String { case debug, info, warning, error }

final class DebugLogger {
    static let shared = DebugLogger()
    private let queue = DispatchQueue(label: "app.prostotrafik.logger")
    private init() {}

    func log(_ level: LogLevel, source: String, _ message: String) {
        queue.async {
            NSLog("[ProstoTrafik][%@][%@] %@", level.rawValue, source, message)
        }
    }
}
