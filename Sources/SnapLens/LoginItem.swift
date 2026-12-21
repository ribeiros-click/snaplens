import AppKit
import ServiceManagement

/// "Iniciar com o macOS" via SMAppService (aparece em Ajustes do Sistema → Geral → Itens de Início).
enum LoginItem {
    private static let autoKey = "loginItem.autoEnabled"

    static var status: SMAppService.Status { SMAppService.mainApp.status }
    static var isOn: Bool { status == .enabled || status == .requiresApproval }

    /// O macOS só aceita registrar de forma confiável um app instalado em /Applications (ou ~/Applications).
    static var isInstalled: Bool {
        let path = Bundle.main.bundleURL.resolvingSymlinksInPath().path
        return path.hasPrefix("/Applications/") || path.hasPrefix(NSHomeDirectory() + "/Applications/")
    }

    enum FirstRunAction: Equatable { case none, enable, ask }

    /// O que fazer na primeira execução a partir de /Applications. Fora da loja, liga direto;
    /// na Mac App Store, só com o consentimento do usuário (regra 2.4.5): pergunta uma vez.
    static func firstRunAction(handled: Bool, installed: Bool, alreadyOn: Bool, appStore: Bool) -> FirstRunAction {
        guard !handled, installed, !alreadyOn else { return .none }
        return appStore ? .ask : .enable
    }

    /// Roda uma única vez: se o usuário mudar depois em Ajustes, a escolha dele é respeitada.
    @MainActor static func handleFirstRun() {
        let action = firstRunAction(handled: UserDefaults.standard.bool(forKey: autoKey), installed: isInstalled,
                                    alreadyOn: status == .enabled, appStore: Distribution.isAppStore)
        guard action != .none else { return }
        UserDefaults.standard.set(true, forKey: autoKey)
        if action == .ask {
            let alert = NSAlert()
            alert.messageText = L("Iniciar o SnapLens com o macOS?")
            alert.informativeText = L("Assim os atalhos de captura ficam disponíveis assim que você entra no Mac. Dá para mudar depois em Ajustes → Geral.")
            alert.addButton(withTitle: L("Iniciar com o macOS"))
            alert.addButton(withTitle: L("Agora não"))
            NSApp.activate(ignoringOtherApps: true)
            guard alert.runModal() == .alertFirstButtonReturn else {
                Trace.log("login item: usuário recusou o início automático")
                return
            }
        }
        do {
            try SMAppService.mainApp.register()
            Trace.log("login item: registrado (\(action == .ask ? "com consentimento" : "automático")) · status=\(status.rawValue)")
        } catch {
            Trace.log("login item: falha ao registrar · \(error.localizedDescription)")
        }
    }

    static func set(_ on: Bool) throws {
        if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
        UserDefaults.standard.set(true, forKey: autoKey)
    }

    static func openSystemSettings() { SMAppService.openSystemSettingsLoginItems() }
}
