import AppKit
#if !CORE_REGRESSION
import XCTest
@testable import SnapLens
#endif

@MainActor
enum StoreRegression {
    static func check(_ condition: @autoclosure () -> Bool, _ message: String) throws {
        if !condition() { throw NSError(domain: "Regression", code: 1, userInfo: [NSLocalizedDescriptionKey: message]) }
    }

    static func withStore(_ body: (Store, URL) throws -> Void) throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("snaplens-test-\(UUID())")
        defer { try? FileManager.default.removeItem(at: dir) }
        try body(Store(dir: dir), dir)
    }

    static func deletedSyncStaysDeleted() throws {
        try withStore { store, dir in
            var item = Item(kind: .clipboardText, text: "received")
            item.device = "PC"
            item.syncId = "remote"
            try store.importSynced(item, data: nil)
            try store.remove(item)
            let reloaded = Store(dir: dir)
            try check(reloaded.syncKnownIDs.contains(item.id), "Forgot local deletion after restart")
            try reloaded.importSynced(item, data: nil)
            try check(reloaded.items.isEmpty, "Reimported deleted item")
            try reloaded.pruneDismissed(before: Date().addingTimeInterval(-90 * 86400))
            try check(reloaded.syncKnownIDs.contains(item.id), "Pruned recent deletion")
        }
    }

    static func clearAndRetentionRememberSync() throws {
        try withStore { store, dir in
            var item = Item(kind: .ocr, text: "received")
            item.device = "PC"
            try store.importSynced(item, data: nil)
            try store.clear { $0.isText }
            try check(Store(dir: dir).syncKnownIDs.contains(item.id), "Clear forgot deletion")
            var old = Item(kind: .ocr, text: "old")
            old.device = "PC"
            old.date = Date().addingTimeInterval(-91 * 86400)
            try store.importSynced(old, data: nil)
            try store.remove(old)
            try store.pruneDismissed(before: Date().addingTimeInterval(-90 * 86400))
            try check(!Store(dir: dir).syncKnownIDs.contains(old.id), "Did not prune old deletion")
        }
    }

    static func failedImageWriteDoesNotInsert() throws {
        try withStore { store, _ in
            try FileManager.default.removeItem(at: store.imagesDir)
            try Data().write(to: store.imagesDir) // arquivo no lugar da pasta, mesmo sob root
            var failed = false
            do { try store.addImage(data: Data([1, 2, 3]), kind: .screenshot) } catch { failed = true }
            try check(failed && store.items.isEmpty, "Published image after failed write")
        }
    }

    static func failedIndexWriteRollsBack() throws {
        try withStore { store, dir in
            let original = try store.addText("keep", kind: .clipboardText)
            let index = dir.appendingPathComponent("history.json")
            try FileManager.default.removeItem(at: index)
            try FileManager.default.createDirectory(at: index, withIntermediateDirectories: false)
            var failed = false
            do { try store.addImage(data: Data([1]), kind: .screenshot) } catch { failed = true }
            try check(failed && store.items.map(\.id) == [original.id], "Index failure changed in-memory library")
            let files = try FileManager.default.contentsOfDirectory(atPath: store.imagesDir.path)
            try check(files.isEmpty, "Failed insertion left image behind")
            failed = false
            do { try store.remove(original) } catch { failed = true }
            try check(failed && store.items.count == 1, "Failed removal lost item")
        }
    }

    static func sharePreservesLatestMetadata() throws {
        try withStore { store, _ in
            let stale = try store.addText("keep", kind: .clipboardText)
            try store.update(id: stale.id) { $0.syncId = "sync"; $0.backups = ["gdrive": "backup"] }
            let updated = try store.update(id: stale.id) { $0.shareID = "share"; $0.shareURL = "https://example.com/s/share" }
            try check(updated?.syncId == "sync" && updated?.backups?["gdrive"] == "backup", "Sharing overwrote concurrent metadata")
            try store.remove(stale)
            let missing = try store.update(id: stale.id) { $0.shareID = "orphan" }
            try check(missing == nil && store.items.isEmpty, "Sharing resurrected deleted item")
        }
    }

    static func anonymousOnlyCopiesPrivatePixels() throws {
        try check(!CaptureMode.anonymous.recordsHistory, "Anonymous capture records history")
        for action in ShotAction.allCases {
            try check(CaptureMode.anonymous.allows(action) == (action == .copy), "Anonymous capture allows persistent/external action")
            try check(CaptureMode.standard.allows(action), "Standard capture lost action")
        }
        let data = Data([1, 2, 3])
        let clipboard = CaptureClipboard.item(data: data)
        try check(clipboard.data(forType: .png) == data, "Clipboard lost pixels")
        try check(clipboard.types.contains(.init("org.nspasteboard.ConcealedType")), "Private clipboard marker missing")
        try check(clipboard.types.contains(.init("org.nspasteboard.TransientType")), "Transient clipboard marker missing")
    }
}

#if !CORE_REGRESSION
@MainActor
final class StoreRegressionTests: XCTestCase {
    func testDeletedSyncStaysDeleted() async throws { try StoreRegression.deletedSyncStaysDeleted() }
    func testClearAndRetentionRememberSync() async throws { try StoreRegression.clearAndRetentionRememberSync() }
    func testFailedImageWriteDoesNotInsert() async throws { try StoreRegression.failedImageWriteDoesNotInsert() }
    func testFailedIndexWriteRollsBack() async throws { try StoreRegression.failedIndexWriteRollsBack() }
    func testSharePreservesLatestMetadata() async throws { try StoreRegression.sharePreservesLatestMetadata() }
    func testAnonymousOnlyCopiesPrivatePixels() async throws { try StoreRegression.anonymousOnlyCopiesPrivatePixels() }
}
#endif
