import Foundation

/// Where the backend lives. Override per scheme with the `VOCABFLOW_API_URL` environment variable,
/// e.g. `http://127.0.0.1:3000` for a local backend on the simulator.
enum APIConfiguration {
    private static let defaultURL = "https://api.syll.me/"

    static var baseURL: URL {
        let value = ProcessInfo.processInfo.environment["VOCABFLOW_API_URL"] ?? defaultURL
        guard let url = URL(string: value) else { fatalError("Invalid API URL: \(value)") }
        return url
    }
}
