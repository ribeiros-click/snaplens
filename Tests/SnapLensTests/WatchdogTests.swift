import Foundation
#if WATCHDOG_REGRESSION
enum Trace { static func log(_ message: String) {} }
#else
import XCTest
@testable import SnapLens
#endif

enum WatchdogRegression {
    static func run() throws {
        func check(_ value: Bool, line: Int = #line) throws {
            if !value { throw NSError(domain: "WatchdogRegression", code: line) }
        }
        let heartbeat = WatchdogHeartbeat()
        try check(heartbeat.poll(at: 0, limit: 20) == .ping)
        // Não empilha blocos na main enquanto ela estiver ocupada.
        try check(heartbeat.poll(at: 2, limit: 20) == .waiting)
        try check(heartbeat.poll(at: 20, limit: 20) == .waiting)
        try check(heartbeat.poll(at: 22, limit: 20) == .stalled(22))
        // Uma pausa longa gera apenas um diagnóstico e permite recuperação.
        try check(heartbeat.poll(at: 1_000, limit: 20) == .waiting)
        try check(heartbeat.acknowledge())
        try check(heartbeat.poll(at: 1_002, limit: 20) == .ping)
        try check(!heartbeat.acknowledge())
        try check(heartbeat.poll(at: 1_004, limit: 20) == .ping)
        try check(heartbeat.poll(at: 2_004, limit: 20) == .stalled(1_000))
        try check(heartbeat.acknowledge())
        try check(heartbeat.poll(at: 2_006, limit: 20) == .ping)
    }
}

#if WATCHDOG_REGRESSION
@main
struct WatchdogRunner {
    static func main() throws {
        try WatchdogRegression.run()
        print("PASS: watchdog limita sondagens, registra uma vez e recupera após pausas")
    }
}
#else
final class WatchdogTests: XCTestCase {
    func testDelayedHeartbeatRecoversWithoutFlooding() throws {
        try WatchdogRegression.run()
    }
}
#endif
