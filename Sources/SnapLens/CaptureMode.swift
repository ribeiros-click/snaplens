import AppKit

enum ShotAction: CaseIterable { case copy, save, ocr, describe, share, lens, qr }

/// O modo anônimo só entrega pixels à área de transferência; não cria Item nem arquivo.
enum CaptureMode {
    case standard, anonymous
    var recordsHistory: Bool { self == .standard }
    func allows(_ action: ShotAction) -> Bool { recordsHistory || action == .copy }
}

/// Monta todos os formatos antes da escrita para não expor pixels sem a marca de privacidade.
enum CaptureClipboard {
    static func item(data: Data) -> NSPasteboardItem {
        let item = NSPasteboardItem()
        item.setData(data, forType: .png)
        if let tiff = NSImage(data: data)?.tiffRepresentation { item.setData(tiff, forType: .tiff) }
        item.setData(Data(), forType: .init("org.nspasteboard.ConcealedType"))
        item.setData(Data(), forType: .init("org.nspasteboard.TransientType"))
        return item
    }
}
