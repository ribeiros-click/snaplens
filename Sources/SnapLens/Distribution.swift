import Foundation

/// Canal de distribuição do build. `./make_appstore.sh` compila com `-DAPPSTORE`
/// (via `APPSTORE=1 ./build.sh`); o DMG e o CI de release compilam sem a flag.
enum Distribution {
    #if APPSTORE
    static let isAppStore = true
    #else
    static let isAppStore = false
    #endif

    /// A Mac App Store entrega as atualizações; o app não pode procurar nem oferecer versão por fora (regra 2.4.5).
    static var checksForUpdates: Bool { !isAppStore }
}
