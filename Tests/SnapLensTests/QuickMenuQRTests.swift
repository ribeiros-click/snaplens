import Foundation
import CoreGraphics
#if !QUICKMENU_QR_REGRESSION
import XCTest
@testable import SnapLens
#endif

/// Leitura do conteúdo de QR Codes e geometria do menu rápido (sem tela).
enum QuickMenuQRRegression {
    static func run() throws {
        func check(_ condition: Bool, line: Int = #line) throws {
            if !condition { throw NSError(domain: "QuickMenuQRRegression", code: line) }
        }

        // Links: só http/https (ou www.) abrem; outros esquemas ficam como texto.
        let link = QRPayload.parse("  https://lens.ribeiros.click/s/abc \n")
        try check(link.kind == .url && link.openURL?.host == "lens.ribeiros.click" && link.raw == "https://lens.ribeiros.click/s/abc")
        try check(QRPayload.parse("www.example.com").openURL?.absoluteString == "https://www.example.com")
        try check(QRPayload.parse("javascript:alert(1)").kind == .text)
        try check(QRPayload.parse("javascript:alert(1)").openURL == nil)
        try check(QRPayload.parse("file:///etc/passwd").openURL == nil)
        try check(QRPayload.parse("olá mundo https://x.com").kind == .text)

        // Wi-Fi com escapes.
        let wifi = QRPayload.parse(#"WIFI:T:WPA;S:Casa\;2;P:a\:b\\c;;"#)
        try check(wifi.kind == .wifi && wifi.openURL == nil)
        try check(wifi.fields.map(\.value) == ["Casa;2", "WPA", #"a:b\c"#])
        try check(QRPayload.parse("WIFI:S:Livre;T:nopass;;").fields.count == 2)

        // Pix copia e cola (EMV): recebedor, cidade, valor e chave; nunca abre nada.
        let pix = "00020126360014BR.GOV.BCB.PIX0114+5511999999999520400005303986540510.005802BR5912Loja Exemplo6009Sao Paulo62070503***6304ABCD"
        let p = QRPayload.parse(pix)
        try check(p.kind == .pix && p.openURL == nil)
        try check(p.fields.map(\.value) == ["Loja Exemplo", "Sao Paulo", "R$ 10.00", "+5511999999999"])
        try check(QRPayload.emv("00").isEmpty && QRPayload.emv("0099abc").isEmpty)  // entrada curta ou truncada não trava

        // E-mail, telefone, SMS, contato.
        let mail = QRPayload.parse("MATMSG:TO:ana@example.com;SUB:Oi;BODY:Tudo bem?;;")
        try check(mail.kind == .email && mail.openURL?.scheme == "mailto" && mail.fields.count == 3)
        let tel = QRPayload.parse("tel:+55 11 9999-0000")
        try check(tel.kind == .phone && tel.openURL?.absoluteString == "tel:+551199990000")
        try check(QRPayload.parse("SMSTO:+5511999:Olá").fields.map(\.value) == ["+5511999", "Olá"])
        try check(QRPayload.parse("BEGIN:VCARD\nFN:Ana\nEND:VCARD").kind == .contact)

        // Estilo do menu: padrão grade; valor desconhecido volta ao padrão.
        try check(QuickMenuStyle(stored: nil) == .grid)
        try check(QuickMenuStyle(stored: "pie") == .pie)
        try check(QuickMenuStyle(stored: "xyz") == .grid)

        // Teclas 1–9.
        try check(QuickMenuLayout.index(forKey: "1", count: 9) == 0)
        try check(QuickMenuLayout.index(forKey: "9", count: 9) == 8)
        try check(QuickMenuLayout.index(forKey: "9", count: 5) == nil)
        try check(QuickMenuLayout.index(forKey: "0", count: 9) == nil)
        try check(QuickMenuLayout.index(forKey: "a", count: 9) == nil)

        // Anel: item 0 no topo; item 1/4 da volta à direita (sentido horário, y para baixo).
        let c = CGPoint(x: 100, y: 100)
        let top = QuickMenuLayout.ringPoint(index: 0, count: 8, radius: 50, center: c)
        try check(abs(top.x - 100) < 0.001 && abs(top.y - 50) < 0.001)
        let right = QuickMenuLayout.ringPoint(index: 2, count: 8, radius: 50, center: c)
        try check(abs(right.x - 150) < 0.001 && abs(right.y - 100) < 0.001)

        // Pizza: fatia sob o ponto, coerente com o anel; centro e fora do anel não escolhem.
        for i in 0..<9 {
            let pt = QuickMenuLayout.ringPoint(index: i, count: 9, radius: 95, center: c)
            try check(QuickMenuLayout.pieIndex(at: pt, center: c, inner: 50, outer: 140, count: 9) == i)
        }
        try check(QuickMenuLayout.pieIndex(at: c, center: c, inner: 50, outer: 140, count: 9) == nil)
        try check(QuickMenuLayout.pieIndex(at: CGPoint(x: 100, y: -60), center: c, inner: 50, outer: 140, count: 9) == nil)

        // Painel: a grade abre com o canto superior esquerdo no mouse; nunca sai da área visível.
        let vis = CGRect(x: 0, y: 0, width: 1000, height: 800)
        try check(QuickMenuLayout.panelOrigin(mouse: CGPoint(x: 300, y: 500), size: CGSize(width: 200, height: 100), visible: vis, centered: false) == CGPoint(x: 300, y: 400))
        try check(QuickMenuLayout.panelOrigin(mouse: CGPoint(x: 300, y: 500), size: CGSize(width: 200, height: 100), visible: vis, centered: true) == CGPoint(x: 200, y: 450))
        try check(QuickMenuLayout.panelOrigin(mouse: CGPoint(x: 990, y: 20), size: CGSize(width: 200, height: 100), visible: vis, centered: false) == CGPoint(x: 800, y: 0))
        try check(QuickMenuLayout.panelOrigin(mouse: CGPoint(x: 5, y: 795), size: CGSize(width: 300, height: 300), visible: vis, centered: true) == CGPoint(x: 0, y: 500))
    }
}

#if !QUICKMENU_QR_REGRESSION
final class QuickMenuQRTests: XCTestCase {
    func testQRPayloadAndQuickMenuLayout() throws { try QuickMenuQRRegression.run() }

    @MainActor func testQuickMenuHasNineItemsWithoutItself() {
        XCTAssertEqual(ShortcutAction.quickMenuItems.count, 9)
        XCTAssertFalse(ShortcutAction.quickMenuItems.contains(.menu))
        XCTAssertEqual(Set(ShortcutAction.quickMenuItems).count, 9)
        XCTAssertEqual(Set(ShortcutAction.allCases).subtracting([.menu]), Set(ShortcutAction.quickMenuItems))
    }
}
#endif
