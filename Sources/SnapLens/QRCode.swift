import SwiftUI
import AppKit
import Vision

/// Leitura de QR Code (e outros códigos 2D) com o Vision: nativo, roda no próprio Mac.
enum QRReader {
    static func read(url: URL) async -> [String] {
        await Task.detached(priority: .userInitiated) { () -> [String] in
            let request = VNDetectBarcodesRequest()
            request.symbologies = [.qr, .microQR, .aztec, .dataMatrix, .pdf417]
            guard (try? VNImageRequestHandler(url: url, options: [:]).perform([request])) != nil else { return [] }
            var seen = Set<String>()
            return (request.results ?? []).compactMap { $0.payloadStringValue }.filter { seen.insert($0).inserted }
        }.value
    }
}

extension QRPayload.Kind {
    var title: String {
        switch self {
        case .url: return L("Link")
        case .wifi: return L("Rede Wi-Fi")
        case .pix: return L("Pix (copia e cola)")
        case .email: return L("E-mail")
        case .phone: return L("Telefone")
        case .sms: return L("SMS")
        case .contact: return L("Contato")
        case .text: return L("Texto")
        }
    }
    var symbol: String {
        switch self {
        case .url: return "link"
        case .wifi: return "wifi"
        case .pix: return "brazilianrealsign.circle"
        case .email: return "envelope"
        case .phone, .sms: return "phone"
        case .contact: return "person.crop.circle"
        case .text: return "text.alignleft"
        }
    }
}

struct QRResultView: View {
    let payloads: [QRPayload]
    var onCopy: (String) -> Void
    var onOpen: (URL) -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Label(payloads.count > 1 ? L("%@ códigos encontrados", "\(payloads.count)") : L("QR Code"),
                          systemImage: "qrcode.viewfinder").font(.headline)
                    Spacer()
                    Text(L("Já copiado para a área de transferência")).font(.caption).foregroundStyle(.secondary)
                }
                ForEach(Array(payloads.enumerated()), id: \.offset) { _, p in card(p) }
            }
            .padding(16)
        }
        .frame(minWidth: 460, minHeight: 220)
    }

    @ViewBuilder private func card(_ p: QRPayload) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(p.kind.title, systemImage: p.kind.symbol).font(.subheadline.weight(.semibold))
            ForEach(Array(p.fields.enumerated()), id: \.offset) { _, f in
                HStack(alignment: .firstTextBaseline) {
                    Text(f.label).foregroundStyle(.secondary).frame(width: 90, alignment: .leading)
                    Text(f.value).textSelection(.enabled)
                    Spacer()
                    if p.kind == .wifi || p.kind == .pix, f.label == L("Senha") || f.label == L("Chave Pix") {
                        Button { onCopy(f.value) } label: { Image(systemName: "doc.on.doc") }
                            .buttonStyle(.borderless).help(L("Copiar"))
                    }
                }
            }
            Text(p.raw)
                .font(.system(size: 12, design: .monospaced))
                .textSelection(.enabled)
                .lineLimit(p.kind == .text || p.kind == .contact ? nil : 3)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(8)
                .background(RoundedRectangle(cornerRadius: 6).fill(.quaternary.opacity(0.5)))
            HStack {
                Button { onCopy(p.raw) } label: { Label(L("Copiar"), systemImage: "doc.on.doc") }
                if let url = p.openURL {
                    Button { onOpen(url) } label: {
                        Label(L("Abrir %@", url.host ?? url.absoluteString), systemImage: "arrow.up.right.square")
                    }
                }
            }
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 10).stroke(.quaternary))
    }
}

@MainActor
enum QRResultWindow {
    private static var window: NSWindow?

    static func show(payloads: [QRPayload], onCopy: @escaping (String) -> Void) {
        window?.close()
        let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 520, height: 320),
                         styleMask: [.titled, .closable, .resizable], backing: .buffered, defer: false)
        w.title = "SnapLens — " + L("Leitura de QR Code")
        w.contentView = NSHostingView(rootView: QRResultView(payloads: payloads, onCopy: onCopy, onOpen: { url in
            NSWorkspace.shared.open(url)
            window?.close()
        }))
        w.isReleasedWhenClosed = false
        w.level = .floating
        w.center()
        window = w
        NSApp.activate(ignoringOtherApps: true)
        w.makeKeyAndOrderFront(nil)
    }
}
