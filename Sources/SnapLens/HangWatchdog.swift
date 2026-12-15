import Foundation

/// Mantém no máximo uma sondagem pendente e emite um diagnóstico por atraso.
/// O lock protege o estado compartilhado entre a thread principal e a vigia.
final class WatchdogHeartbeat: @unchecked Sendable {
    enum Action: Equatable {
        case ping, waiting, stalled(TimeInterval)
    }

    private let lock = NSLock()
    private var pendingSince: TimeInterval?
    private var reported = false

    func poll(at now: TimeInterval, limit: TimeInterval) -> Action {
        lock.lock()
        defer { lock.unlock() }
        guard let sent = pendingSince else {
            pendingSince = now
            return .ping
        }
        let elapsed = now - sent
        guard elapsed > limit, !reported else { return .waiting }
        reported = true
        return .stalled(elapsed)
    }

    @discardableResult
    func acknowledge() -> Bool {
        lock.lock()
        defer { lock.unlock() }
        let recovered = reported
        pendingSince = nil
        reported = false
        return recovered
    }
}

/// Vigia apenas de diagnóstico: suspensão do Mac e pausas temporárias não podem
/// encerrar o aplicativo. Usa relógio monotônico para ignorar ajustes de data/hora.
enum HangWatchdog {
    static func start() {
        let heartbeat = WatchdogHeartbeat()
        let t = Thread {
            while true {
                let now = Double(DispatchTime.now().uptimeNanoseconds) / 1_000_000_000
                switch heartbeat.poll(at: now, limit: 20) {
                case .ping:
                    DispatchQueue.main.async {
                        if heartbeat.acknowledge() { Trace.log("HANG: thread principal voltou a responder") }
                    }
                case .stalled(let elapsed):
                    Trace.log("HANG: thread principal sem responder há \(Int(elapsed))s — aguardando recuperação sem encerrar o app")
                case .waiting:
                    break
                }
                Thread.sleep(forTimeInterval: 2)
            }
        }
        t.name = "snaplens.hang-watchdog"
        t.qualityOfService = .utility
        t.start()
    }
}
