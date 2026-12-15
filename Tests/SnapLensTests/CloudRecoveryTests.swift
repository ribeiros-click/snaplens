import Foundation
#if !CLOUD_RECOVERY_REGRESSION
import XCTest
@testable import SnapLens
#endif

enum CloudRecoveryRegression {
    static func run() throws {
        func check(_ condition: Bool, line: Int = #line) throws {
            if !condition { throw NSError(domain: "CloudRecoveryRegression", code: line) }
        }
        let revoked = Data(#"{"error":"invalid_grant","error_description":"expired"}"#.utf8)
        try check(CloudRecovery.requiresReconnect(status: 400, data: revoked))
        try check(CloudRecovery.requiresReconnect(status: 401, data: revoked))
        // Falhas do serviço, configuração ou respostas inválidas não revogam a conta.
        for status in [200, 429, 500, 503] {
            try check(!CloudRecovery.requiresReconnect(status: status, data: revoked))
        }
        for error in ["invalid_client", "invalid_request", "temporarily_unavailable"] {
            let data = try JSONSerialization.data(withJSONObject: ["error": error])
            try check(!CloudRecovery.requiresReconnect(status: 400, data: data))
        }
        try check(!CloudRecovery.requiresReconnect(status: 401, data: Data()))

        var retry = CloudRetry()
        var now: TimeInterval = 100
        try check(retry.allows(at: now))
        for delay: TimeInterval in [60, 120, 240, 480, 900, 900] {
            retry.failed(at: now)
            try check(!retry.allows(at: now))
            try check(!retry.allows(at: now + delay - 0.1))
            try check(retry.allows(at: now + delay))
            now += delay
        }
        // Login/manual ou sucesso liberam uma nova tentativa imediatamente.
        retry.reset()
        try check(retry.allows(at: now))
        retry.failed(at: now)
        try check(retry.nextAttempt == now + 60)
    }
}

#if CLOUD_RECOVERY_REGRESSION
@main
struct CloudRecoveryRunner {
    static func main() throws {
        try CloudRecoveryRegression.run()
        print("PASS: conta revogada, falhas temporárias e intervalo progressivo de tentativas")
    }
}
#else
final class CloudRecoveryTests: XCTestCase {
    func testReconnectAndRetryPolicy() throws { try CloudRecoveryRegression.run() }
}
#endif
