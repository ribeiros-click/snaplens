import Foundation

/// Interpreta o conteúdo lido de um QR Code (sem tela): link, Wi-Fi, Pix, e-mail, telefone, SMS, contato ou texto.
/// Links nunca abrem sozinhos: a janela de resultado mostra o endereço e só abre se a pessoa clicar.
struct QRPayload: Equatable {
    enum Kind: String { case url, wifi, pix, email, phone, sms, contact, text }

    let raw: String
    let kind: Kind
    /// Campos para mostrar (rótulo → valor), na ordem.
    let fields: [Field]
    /// Destino de "Abrir", quando faz sentido (http/https, mailto, tel).
    let openURL: URL?

    struct Field: Equatable { let label: String; let value: String }

    static func parse(_ text: String) -> QRPayload {
        let raw = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let upper = raw.uppercased()

        if upper.hasPrefix("WIFI:") {
            let f = keyValues(String(raw.dropFirst(5)))
            var fields = [Field(label: L("Rede"), value: f["S"] ?? "")]
            let security = (f["T"] ?? "").uppercased()
            fields.append(Field(label: L("Segurança"), value: security.isEmpty || security == "NOPASS" ? L("Aberta") : security))
            if let p = f["P"], !p.isEmpty { fields.append(Field(label: L("Senha"), value: p)) }
            return QRPayload(raw: raw, kind: .wifi, fields: fields, openURL: nil)
        }

        if upper.hasPrefix("000201"), upper.contains("BR.GOV.BCB.PIX") {
            let top = emv(raw)
            var fields: [Field] = []
            if let name = top["59"], !name.isEmpty { fields.append(Field(label: L("Recebedor"), value: name)) }
            if let city = top["60"], !city.isEmpty { fields.append(Field(label: L("Cidade"), value: city)) }
            if let amount = top["54"], !amount.isEmpty { fields.append(Field(label: L("Valor"), value: "R$ " + amount)) }
            if let account = top["26"].map(emv), let key = account["01"], !key.isEmpty {
                fields.append(Field(label: L("Chave Pix"), value: key))
            }
            return QRPayload(raw: raw, kind: .pix, fields: fields, openURL: nil)
        }

        if upper.hasPrefix("MATMSG:") {
            let f = keyValues(String(raw.dropFirst(7)))
            let to = f["TO"] ?? ""
            var fields = [Field(label: L("Para"), value: to)]
            if let s = f["SUB"], !s.isEmpty { fields.append(Field(label: L("Assunto"), value: s)) }
            if let b = f["BODY"], !b.isEmpty { fields.append(Field(label: L("Mensagem"), value: b)) }
            return QRPayload(raw: raw, kind: .email, fields: fields, openURL: mailto(to))
        }
        if upper.hasPrefix("MAILTO:") {
            let to = String(raw.dropFirst(7)).components(separatedBy: "?")[0]
            return QRPayload(raw: raw, kind: .email, fields: [Field(label: L("Para"), value: to)],
                             openURL: URL(string: raw))
        }
        if upper.hasPrefix("TEL:") {
            let n = String(raw.dropFirst(4))
            return QRPayload(raw: raw, kind: .phone, fields: [Field(label: L("Telefone"), value: n)],
                             openURL: URL(string: "tel:" + n.filter { $0.isNumber || $0 == "+" }))
        }
        if upper.hasPrefix("SMSTO:") || upper.hasPrefix("SMS:") {
            let parts = raw.split(separator: ":", maxSplits: 2, omittingEmptySubsequences: false).map(String.init)
            var fields = [Field(label: L("Telefone"), value: parts.count > 1 ? parts[1] : "")]
            if parts.count > 2, !parts[2].isEmpty { fields.append(Field(label: L("Mensagem"), value: parts[2])) }
            return QRPayload(raw: raw, kind: .sms, fields: fields, openURL: nil)
        }
        if upper.hasPrefix("BEGIN:VCARD") || upper.hasPrefix("MECARD:") {
            return QRPayload(raw: raw, kind: .contact, fields: [], openURL: nil)
        }
        if let url = webURL(raw) {
            return QRPayload(raw: raw, kind: .url, fields: [Field(label: L("Site"), value: url.host ?? raw)], openURL: url)
        }
        return QRPayload(raw: raw, kind: .text, fields: [], openURL: nil)
    }

    /// Só http/https (ou "www." sem esquema) viram link; outros esquemas ficam como texto.
    static func webURL(_ s: String) -> URL? {
        guard !s.contains(where: { $0.isWhitespace }) else { return nil }
        let lower = s.lowercased()
        let candidate = lower.hasPrefix("www.") ? "https://" + s : s
        guard let url = URL(string: candidate), let scheme = url.scheme?.lowercased(),
              scheme == "http" || scheme == "https", let host = url.host, !host.isEmpty else { return nil }
        return url
    }

    private static func mailto(_ to: String) -> URL? {
        to.isEmpty ? nil : URL(string: "mailto:" + (to.addingPercentEncoding(withAllowedCharacters: .urlUserAllowed) ?? to))
    }

    /// Campos "K:valor;" do padrão de QR Codes de Wi-Fi e e-mail (com escapes \; \, \: \\).
    static func keyValues(_ s: String) -> [String: String] {
        var out: [String: String] = [:]
        var key = "", value = "", inValue = false, escape = false
        for ch in s {
            if escape { if inValue { value.append(ch) } else { key.append(ch) }; escape = false; continue }
            switch ch {
            case "\\": escape = true
            case ":" where !inValue: inValue = true
            case ";":
                if !key.isEmpty { out[key.uppercased()] = value }
                key = ""; value = ""; inValue = false
            default: if inValue { value.append(ch) } else { key.append(ch) }
            }
        }
        if !key.isEmpty { out[key.uppercased()] = value }
        return out
    }

    /// TLV do padrão EMV (Pix "copia e cola"): id de 2 dígitos, tamanho de 2 dígitos, valor.
    static func emv(_ s: String) -> [String: String] {
        var out: [String: String] = [:]
        var i = s.startIndex
        while s.distance(from: i, to: s.endIndex) >= 4 {
            let id = String(s[i..<s.index(i, offsetBy: 2)])
            guard let len = Int(s[s.index(i, offsetBy: 2)..<s.index(i, offsetBy: 4)]) else { break }
            let start = s.index(i, offsetBy: 4)
            guard s.distance(from: start, to: s.endIndex) >= len else { break }
            let end = s.index(start, offsetBy: len)
            out[id] = String(s[start..<end])
            i = end
        }
        return out
    }
}
