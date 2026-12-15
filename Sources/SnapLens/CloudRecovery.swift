import Foundation

/// Decisões de recuperação sem rede, Keychain ou interface.
enum CloudRecovery {
    static func requiresReconnect(status: Int, data: Data) -> Bool {
        guard status == 400 || status == 401,
              let body = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] else { return false }
        return body["error"] as? String == "invalid_grant"
    }
}

/// Novas capturas não devem provocar uma tempestade de tentativas durante falhas.
/// O relógio monotônico não muda quando o usuário ajusta a data do Mac.
struct CloudRetry {
    private(set) var failures = 0
    private(set) var nextAttempt: TimeInterval = 0

    func allows(at now: TimeInterval) -> Bool { now >= nextAttempt }

    mutating func failed(at now: TimeInterval) {
        failures = min(failures + 1, 5)
        nextAttempt = now + min(60 * pow(2, Double(failures - 1)), 900)
    }

    mutating func reset() { self = CloudRetry() }

    static var now: TimeInterval { Double(DispatchTime.now().uptimeNanoseconds) / 1_000_000_000 }
}
