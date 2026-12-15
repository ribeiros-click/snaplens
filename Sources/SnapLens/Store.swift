import AppKit
import ImageIO

enum ItemKind: String, Codable {
    case screenshot, clipboardImage, clipboardText, ocr, ai, video
    var isImage: Bool { self == .screenshot || self == .clipboardImage }
    var isText: Bool { self == .clipboardText || self == .ocr || self == .ai }
}

struct Item: Codable, Identifiable, Equatable {
    var id = UUID()
    var date = Date()
    var kind: ItemKind
    var text: String?
    var file: String?
    var source: String?
    var duration: Double?
    // Link público (lens.ribeiros.click, ou arquivo no OneDrive / Google Drive)
    var shareID: String?
    var shareURL: String?
    var shareExpires: Date?
    var shareToken: String?
    var shareOnce: Bool?
    /// "onedrive" / "gdrive" quando o link é de um arquivo no Drive do usuário; nil = servidor SnapLens.
    var shareDrive: String?
    /// Backup automático: id do arquivo em cada Drive ("onedrive"/"gdrive" → id).
    var backups: [String: String]?
    /// Sincronização entre dispositivos: id do arquivo na pasta "SnapLens Sync" do Google Drive.
    var syncId: String?
    /// Nome do computador de origem, quando o item veio de outro dispositivo (nil = criado aqui).
    var device: String?
}

@MainActor
final class Store: ObservableObject {
    static let shared = Store()
    static let maxItems = 500

    @Published private(set) var items: [Item] = []
    /// Postada a cada item novo (object = o Store), para o backup automático.
    static let inserted = Notification.Name("SnapLensStoreInserted")

    let dir: URL
    let imagesDir: URL
    let videosDir: URL
    private var indexURL: URL { dir.appendingPathComponent("history.json") }
    private var dismissedURL: URL { dir.appendingPathComponent("sync-dismissed.json") }
    /// Itens vindos de outro dispositivo que foram apagados aqui (id → data do item), para a sincronização não os trazer de volta.
    private(set) var dismissedSync: [UUID: Date] = [:]

    init(dir customDir: URL? = nil) {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        dir = customDir ?? base.appendingPathComponent("SnapLens", isDirectory: true)
        imagesDir = dir.appendingPathComponent("images", isDirectory: true)
        videosDir = dir.appendingPathComponent("videos", isDirectory: true)
        try? FileManager.default.createDirectory(at: imagesDir, withIntermediateDirectories: true)
        try? FileManager.default.createDirectory(at: videosDir, withIntermediateDirectories: true)
        if let data = try? Data(contentsOf: indexURL),
           let decoded = try? JSONDecoder().decode([Item].self, from: data) {
            items = decoded
        }
        if let data = try? Data(contentsOf: dismissedURL),
           let decoded = try? JSONDecoder().decode([UUID: Date].self, from: data) {
            dismissedSync = decoded
        }
    }

    /// Ids que a sincronização não deve baixar: os que já estão aqui e os recebidos que foram apagados.
    var syncKnownIDs: Set<UUID> { Set(items.map(\.id)).union(dismissedSync.keys) }

    /// Esquece apenas exclusões fora da maior janela possível de sincronização.
    func pruneDismissed(before date: Date) throws {
        let kept = dismissedSync.filter { $0.value >= date }
        guard kept.count != dismissedSync.count else { return }
        try persistDismissed(kept)
        dismissedSync = kept
    }

    func url(for item: Item) -> URL? {
        item.file.map { (item.kind == .video ? videosDir : imagesDir).appendingPathComponent($0) }
    }

    @discardableResult
    func addImage(data: Data, kind: ItemKind, text: String? = nil) throws -> Item {
        let name = UUID().uuidString + ".png"
        let url = imagesDir.appendingPathComponent(name)
        try data.write(to: url, options: .atomic)
        do { return try insert(Item(kind: kind, text: text, file: name)) }
        catch { try? FileManager.default.removeItem(at: url); throw error }
    }

    @discardableResult
    func addText(_ text: String, kind: ItemKind, source: String? = nil) throws -> Item {
        try insert(Item(kind: kind, text: text, source: source))
    }

    @discardableResult
    func addVideo(file: String, duration: Double, source: String?) throws -> Item {
        try insert(Item(kind: .video, file: file, source: source, duration: duration))
    }

    private func insert(_ item: Item) throws -> Item {
        var next = items
        next.insert(item, at: 0)
        try commitWithLimit(next)
        NotificationCenter.default.post(name: Self.inserted, object: self)
        return item
    }

    /// Revalida após o download: o usuário pode ter apagado o item enquanto a rede respondia.
    func importSynced(_ item: Item, data: Data?) throws {
        guard !syncKnownIDs.contains(item.id) else { return }
        let fileURL = url(for: item)
        if let data, let fileURL { try data.write(to: fileURL, options: .atomic) }
        var next = items
        let i = next.firstIndex(where: { $0.date < item.date }) ?? next.count
        next.insert(item, at: i)
        do { try commitWithLimit(next) }
        catch { if let fileURL { try? FileManager.default.removeItem(at: fileURL) }; throw error }
    }

    func update(_ item: Item) throws {
        guard let i = items.firstIndex(where: { $0.id == item.id }) else { return }
        var next = items
        next[i] = item
        try persist(next)
        items = next
    }

    /// Altera somente os campos desejados da versão mais recente do item.
    @discardableResult
    func update(id: UUID, mutate: (inout Item) -> Void) throws -> Item? {
        guard var current = items.first(where: { $0.id == id }) else { return nil }
        mutate(&current)
        try update(current)
        return current
    }

    func remove(_ item: Item) throws {
        try removeItems(items.filter { $0.id == item.id })
    }

    func clear(where match: (ItemKind) -> Bool) throws {
        try removeItems(items.filter { match($0.kind) })
    }

    private func removeItems(_ removed: [Item]) throws {
        let ids = Set(removed.map(\.id))
        // Persiste a exclusão antes de apagar arquivos ou publicar a nova Biblioteca.
        try dismiss(removed)
        let next = items.filter { !ids.contains($0.id) }
        try persist(next)
        items = next
        removed.forEach(deleteFile)
    }

    private func commitWithLimit(_ proposed: [Item]) throws {
        var next = proposed
        var removed: [Item] = []
        while next.filter({ $0.kind != .video }).count > Self.maxItems,
              let i = next.lastIndex(where: { $0.kind != .video }) {
            removed.append(next.remove(at: i))
        }
        try dismiss(removed)
        try persist(next)
        items = next
        removed.forEach(deleteFile)
    }

    private func deleteFile(_ item: Item) {
        guard let u = url(for: item) else { return }
        do { try FileManager.default.removeItem(at: u) }
        catch { Trace.log("store: falha ao apagar arquivo: \(error.localizedDescription)") }
    }

    private func dismiss(_ removed: [Item]) throws {
        let received = removed.filter { $0.device != nil }
        guard !received.isEmpty else { return }
        var next = dismissedSync
        for item in received { next[item.id] = item.date }
        try persistDismissed(next)
        dismissedSync = next
    }

    private func persistDismissed(_ next: [UUID: Date]) throws {
        try JSONEncoder().encode(next).write(to: dismissedURL, options: .atomic)
    }

    private func persist(_ next: [Item]) throws {
        try JSONEncoder().encode(next).write(to: indexURL, options: .atomic)
    }

    /// Adaptador para ações da interface: nenhum aviso de sucesso após falha de persistência.
    @discardableResult
    func perform<T>(_ operation: () throws -> T) -> T? {
        do { return try operation() }
        catch {
            Trace.log("store: \(error.localizedDescription)")
            Toast.show(L("Não foi possível salvar a Biblioteca: %@", error.localizedDescription), symbol: "exclamationmark.triangle.fill")
            return nil
        }
    }

}

func pngData(from image: NSImage) -> Data? {
    guard let tiff = image.tiffRepresentation, let rep = NSBitmapImageRep(data: tiff) else { return nil }
    return rep.representation(using: .png, properties: [:])
}

func loadThumbnail(_ url: URL, maxSize: Int = 480) -> NSImage? {
    guard let src = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
    let opts: [CFString: Any] = [
        kCGImageSourceCreateThumbnailFromImageAlways: true,
        kCGImageSourceCreateThumbnailWithTransform: true,
        kCGImageSourceThumbnailMaxPixelSize: maxSize,
    ]
    guard let cg = CGImageSourceCreateThumbnailAtIndex(src, 0, opts as CFDictionary) else { return nil }
    return NSImage(cgImage: cg, size: NSSize(width: cg.width, height: cg.height))
}
