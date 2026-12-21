import Foundation
#if canImport(FoundationModels)
import FoundationModels
#endif

/// Modelo de linguagem da Apple Intelligence, que roda no próprio Mac (macOS 26+): grátis, offline, sem chave.
/// Ele só recebe texto, então a descrição parte do que o Vision extrai da imagem (elementos e texto).
enum AppleAI {
    /// Limite do texto da imagem enviado ao modelo (a janela de contexto do modelo do sistema é pequena).
    static let maxTextChars = 6000

    static var isAvailable: Bool {
        #if canImport(FoundationModels)
        if #available(macOS 26.0, *) {
            if case .available = SystemLanguageModel.default.availability { return true }
        }
        #endif
        return false
    }

    /// Por que o modelo não está disponível, para mostrar em Ajustes (nil se está disponível).
    static var unavailableReason: String? {
        #if canImport(FoundationModels)
        if #available(macOS 26.0, *) {
            switch SystemLanguageModel.default.availability {
            case .available: return nil
            case .unavailable(.deviceNotEligible): return L("Este Mac não é compatível com a Apple Intelligence.")
            case .unavailable(.appleIntelligenceNotEnabled): return L("Ative a Apple Intelligence em Ajustes do Sistema para usar.")
            case .unavailable(.modelNotReady): return L("O modelo da Apple Intelligence ainda está sendo baixado. Tente mais tarde.")
            case .unavailable: return L("A Apple Intelligence não está disponível agora.")
            }
        }
        #endif
        return L("Requer macOS 26 ou posterior com a Apple Intelligence.")
    }

    /// Pedido ao modelo a partir do que o Vision encontrou na imagem.
    static func prompt(labels: [String], text: String) -> String {
        var p = L("Escreva uma descrição clara e objetiva de uma captura de tela, em português do Brasil, a partir das informações extraídas dela abaixo. Não invente detalhes que não estejam nas informações. Se houver texto, termine com uma seção chamada \"Texto na imagem\" com o texto transcrito fielmente.")
        if !labels.isEmpty { p += "\n\n" + L("Elementos detectados: ") + labels.joined(separator: ", ") }
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if !t.isEmpty { p += "\n\n" + L("Texto na imagem:") + "\n" + String(t.prefix(maxTextChars)) }
        return p
    }

    static func describe(labels: [String], text: String) async throws -> String {
        #if canImport(FoundationModels)
        if #available(macOS 26.0, *) {
            let session = LanguageModelSession()
            let out = try await session.respond(to: prompt(labels: labels, text: text)).content
                .trimmingCharacters(in: .whitespacesAndNewlines)
            guard !out.isEmpty else { throw AIError(message: L("Resposta vazia do provedor.")) }
            return out
        }
        #endif
        throw AIError(message: unavailableReason ?? "")
    }
}
