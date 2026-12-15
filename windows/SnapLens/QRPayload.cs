using static SnapLens.Loc;

namespace SnapLens;

public enum QRKind { url, wifi, pix, email, phone, sms, contact, text }

/// Interpreta o conteúdo lido de um QR Code (sem tela): link, Wi-Fi, Pix, e-mail, telefone, SMS, contato ou texto.
/// Links nunca abrem sozinhos: a janela de resultado mostra o endereço e só abre se a pessoa clicar.
/// Mesmas regras do QRPayload.swift.
public sealed record QRPayload(string Raw, QRKind Kind, IReadOnlyList<(string Label, string Value)> Fields, Uri? OpenUrl)
{
    public static QRPayload Parse(string text)
    {
        var raw = text.Trim();
        var upper = raw.ToUpperInvariant();
        var fields = new List<(string, string)>();

        if (upper.StartsWith("WIFI:"))
        {
            var f = KeyValues(raw[5..]);
            fields.Add((L("Rede"), f.GetValueOrDefault("S", "")));
            var security = f.GetValueOrDefault("T", "").ToUpperInvariant();
            fields.Add((L("Segurança"), security.Length == 0 || security == "NOPASS" ? L("Aberta") : security));
            if (f.TryGetValue("P", out var p) && p.Length > 0) fields.Add((L("Senha"), p));
            return new(raw, QRKind.wifi, fields, null);
        }

        if (upper.StartsWith("000201") && upper.Contains("BR.GOV.BCB.PIX"))
        {
            var top = Emv(raw);
            if (top.TryGetValue("59", out var name) && name.Length > 0) fields.Add((L("Recebedor"), name));
            if (top.TryGetValue("60", out var city) && city.Length > 0) fields.Add((L("Cidade"), city));
            if (top.TryGetValue("54", out var amount) && amount.Length > 0) fields.Add((L("Valor"), "R$ " + amount));
            if (top.TryGetValue("26", out var account) && Emv(account).TryGetValue("01", out var key) && key.Length > 0)
                fields.Add((L("Chave Pix"), key));
            return new(raw, QRKind.pix, fields, null);
        }

        if (upper.StartsWith("MATMSG:"))
        {
            var f = KeyValues(raw[7..]);
            var to = f.GetValueOrDefault("TO", "");
            fields.Add((L("Para"), to));
            if (f.TryGetValue("SUB", out var s) && s.Length > 0) fields.Add((L("Assunto"), s));
            if (f.TryGetValue("BODY", out var b) && b.Length > 0) fields.Add((L("Mensagem"), b));
            return new(raw, QRKind.email, fields, to.Length == 0 ? null : TryUri("mailto:" + Uri.EscapeDataString(to).Replace("%40", "@")));
        }
        if (upper.StartsWith("MAILTO:"))
        {
            fields.Add((L("Para"), raw[7..].Split('?')[0]));
            return new(raw, QRKind.email, fields, TryUri(raw));
        }
        if (upper.StartsWith("TEL:"))
        {
            var n = raw[4..];
            fields.Add((L("Telefone"), n));
            return new(raw, QRKind.phone, fields, TryUri("tel:" + new string(n.Where(c => char.IsDigit(c) || c == '+').ToArray())));
        }
        if (upper.StartsWith("SMSTO:") || upper.StartsWith("SMS:"))
        {
            var parts = raw.Split(':', 3);
            fields.Add((L("Telefone"), parts.Length > 1 ? parts[1] : ""));
            if (parts.Length > 2 && parts[2].Length > 0) fields.Add((L("Mensagem"), parts[2]));
            return new(raw, QRKind.sms, fields, null);
        }
        if (upper.StartsWith("BEGIN:VCARD") || upper.StartsWith("MECARD:"))
            return new(raw, QRKind.contact, fields, null);
        if (WebUrl(raw) is Uri url)
        {
            fields.Add((L("Site"), url.Host));
            return new(raw, QRKind.url, fields, url);
        }
        return new(raw, QRKind.text, fields, null);
    }

    /// Só http/https (ou "www." sem esquema) viram link; outros esquemas ficam como texto.
    public static Uri? WebUrl(string s)
    {
        if (s.Length == 0 || s.Any(char.IsWhiteSpace)) return null;
        var candidate = s.StartsWith("www.", StringComparison.OrdinalIgnoreCase) ? "https://" + s : s;
        return Uri.TryCreate(candidate, UriKind.Absolute, out var u) && (u.Scheme == Uri.UriSchemeHttp || u.Scheme == Uri.UriSchemeHttps)
               && u.Host.Length > 0 ? u : null;
    }

    private static Uri? TryUri(string s) => Uri.TryCreate(s, UriKind.Absolute, out var u) ? u : null;

    /// Campos "K:valor;" do padrão de QR Codes de Wi-Fi e e-mail (com escapes \; \, \: \\).
    public static Dictionary<string, string> KeyValues(string s)
    {
        var o = new Dictionary<string, string>();
        var key = new System.Text.StringBuilder();
        var value = new System.Text.StringBuilder();
        bool inValue = false, escape = false;
        foreach (var ch in s)
        {
            if (escape) { (inValue ? value : key).Append(ch); escape = false; continue; }
            if (ch == '\\') escape = true;
            else if (ch == ':' && !inValue) inValue = true;
            else if (ch == ';')
            {
                if (key.Length > 0) o[key.ToString().ToUpperInvariant()] = value.ToString();
                key.Clear(); value.Clear(); inValue = false;
            }
            else (inValue ? value : key).Append(ch);
        }
        if (key.Length > 0) o[key.ToString().ToUpperInvariant()] = value.ToString();
        return o;
    }

    /// TLV do padrão EMV (Pix "copia e cola"): id de 2 dígitos, tamanho de 2 dígitos, valor.
    public static Dictionary<string, string> Emv(string s)
    {
        var o = new Dictionary<string, string>();
        int i = 0;
        while (s.Length - i >= 4)
        {
            var id = s.Substring(i, 2);
            if (!int.TryParse(s.AsSpan(i + 2, 2), out var len) || len < 0 || s.Length - (i + 4) < len) break;
            o[id] = s.Substring(i + 4, len);
            i += 4 + len;
        }
        return o;
    }
}

public static class QRKindExt
{
    public static string Title(this QRKind k) => k switch
    {
        QRKind.url => L("Link"),
        QRKind.wifi => L("Rede Wi-Fi"),
        QRKind.pix => L("Pix (copia e cola)"),
        QRKind.email => L("E-mail"),
        QRKind.phone => L("Telefone"),
        QRKind.sms => L("SMS"),
        QRKind.contact => L("Contato"),
        _ => L("Texto"),
    };
}
