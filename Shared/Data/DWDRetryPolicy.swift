import Foundation

/// The one retry rule: direct DWD requests, radar images and the push backend. It covers the HTTP-200
/// `InvalidDimensionValue` XML answers of the DWD GetMap service (measured: about one in three, randomly
/// alternating, also for valid runs).
enum DWDRetryPolicy {
    static let maxAttempts = 3

    /// Delay before retry number `attempt` (1 = first retry): 0.3 s, 0.6 s, each ±25 % jitter.
    static func delay(afterAttempt attempt: Int, jitter: Double = Double.random(in: 0.75...1.25)) -> TimeInterval {
        0.3 * pow(2, Double(max(0, attempt - 1))) * jitter
    }

    static func shouldRetry(_ error: Error?, attempt: Int) -> Bool {
        (error as? DWDDataError) == .runUnavailable && attempt < maxAttempts
    }

    /// Short-lived gateway/transport failures. Never `.cancelled`, 4xx, offline or Low Data Mode.
    static func isTransient(statusCode: Int) -> Bool { [502, 503, 504].contains(statusCode) }

    static func isTransient(_ error: URLError) -> Bool {
        switch error.code {
        case .timedOut, .networkConnectionLost, .cannotConnectToHost, .dnsLookupFailed: true
        default: false
        }
    }
}
