import AppKit

// Adaptadores de UI para compilar o Store real sem iniciar o aplicativo nem acessar dados do usuário.
enum Trace { static func log(_ text: String) {} }
enum Toast { static func show(_ text: String, symbol: String) {} }
func L(_ key: String, _ value: String) -> String { String(format: key, value) }

@main
struct CoreRunner {
    @MainActor static func main() throws {
        let tests: [(String, () throws -> Void)] = [
            ("exclusão local persiste", StoreRegression.deletedSyncStaysDeleted),
            ("limpeza e retenção das exclusões", StoreRegression.clearAndRetentionRememberSync),
            ("falha de escrita da imagem", StoreRegression.failedImageWriteDoesNotInsert),
            ("falha do índice desfaz inserção", StoreRegression.failedIndexWriteRollsBack),
            ("compartilhamento preserva metadados", StoreRegression.sharePreservesLatestMetadata),
            ("modo anônimo e marcadores privados", StoreRegression.anonymousOnlyCopiesPrivatePixels),
        ]
        for (name, run) in tests { try run(); print("PASS: \(name)") }
        print("\(tests.count) regressões passaram")
    }
}
