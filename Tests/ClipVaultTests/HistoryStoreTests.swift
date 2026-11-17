import Foundation
import Testing
@testable import ClipVault

@Suite(.serialized)
@MainActor
struct HistoryStoreTests {
    private func directory() throws -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("ClipVaultTests-\(UUID())")
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    private func text(_ value: String, kind: ClipKind = .text) -> ClipItem {
        ClipItem(kind: kind, text: value, hash: HistoryStore.hash(of: value))
    }

    @Test func flushPersistsLatestMutationAndReloads() throws {
        let dir = try directory()
        defer { try? FileManager.default.removeItem(at: dir) }
        let store = HistoryStore(baseDir: dir, saveDelay: 60)
        let item = text("not lost at quit")
        store.ingest(item)
        store.togglePin(item)
        #expect(store.flush())
        let loaded = HistoryStore(baseDir: dir)
        #expect(loaded.items.count == 1)
        #expect(loaded.items.first?.id == item.id)
        #expect(loaded.items.first?.isPinned == true)
        #expect(loaded.storageWarning == nil)
    }

    @Test func dedupKeepsOriginalIdentityPinAndSharedBlob() throws {
        let dir = try directory()
        defer { try? FileManager.default.removeItem(at: dir) }
        let store = HistoryStore(baseDir: dir)
        let data = Data([1, 2, 3])
        let file = try #require(store.writeBlob(data, ext: "png"))
        let item = ClipItem(kind: .image, imageFile: file, thumbFile: file, hash: "same-image")
        store.ingest(item)
        store.togglePin(item)
        // Ingesting the same object must not delete the retained item's blobs.
        store.ingest(item)
        #expect(store.flush())
        #expect(store.items.count == 1)
        #expect(store.items[0].id == item.id)
        #expect(store.items[0].useCount == 2)
        #expect(store.items[0].isPinned)
        #expect(store.blobData(file) == data)
    }

    @Test func dedupDiscardsOnlyNewUnreferencedBlobsAfterCommit() throws {
        let dir = try directory()
        defer { try? FileManager.default.removeItem(at: dir) }
        let store = HistoryStore(baseDir: dir)
        let first = try #require(store.writeBlob(Data([1]), ext: "png"))
        let second = try #require(store.writeBlob(Data([1]), ext: "png"))
        store.ingest(ClipItem(kind: .image, imageFile: first, hash: "image"))
        store.ingest(ClipItem(kind: .image, imageFile: second, hash: "image"))
        #expect(store.blobData(second) != nil) // no early deletion before index commit
        #expect(store.flush())
        #expect(store.blobData(first) != nil)
        #expect(store.blobData(second) == nil)
    }

    @Test func differentKindsAreNotDeduplicatedByPlainText() throws {
        let dir = try directory()
        defer { try? FileManager.default.removeItem(at: dir) }
        let store = HistoryStore(baseDir: dir)
        store.ingest(text("same", kind: .text))
        store.ingest(text("same", kind: .richText))
        #expect(store.items.count == 2)
        #expect(store.flush())
    }

    @Test func limitPreservesPinnedItemsAndAppliesImmediately() throws {
        let dir = try directory()
        defer { try? FileManager.default.removeItem(at: dir) }
        var limit = 20
        let store = HistoryStore(baseDir: dir, historyLimit: { limit })
        let pinned = text("keep me")
        store.ingest(pinned)
        store.togglePin(pinned)
        for n in 0..<20 { store.ingest(text("clip-\(n)")) }
        #expect(store.items.count == 21)
        limit = 10
        store.applyHistoryLimit()
        #expect(store.items.count == 11)
        #expect(store.items.contains { $0.id == pinned.id })
        #expect(store.items.contains { $0.text == "clip-19" })
        #expect(!store.items.contains { $0.text == "clip-0" })
        store.togglePin(pinned)
        #expect(store.items.count == 10)
        #expect(store.flush())
    }

    @Test func clearKeepsPinsAndDoesNotLeaveDeletedHistoryInBackup() throws {
        let dir = try directory()
        defer { try? FileManager.default.removeItem(at: dir) }
        let store = HistoryStore(baseDir: dir)
        let pinned = text("pinned")
        store.ingest(pinned)
        store.togglePin(pinned)
        let file = try #require(store.writeBlob(Data([42]), ext: "png"))
        store.ingest(ClipItem(kind: .image, imageFile: file, hash: "removed"))
        #expect(store.flush())
        store.clear(includingPinned: false)
        #expect(store.flush())
        #expect(store.items.map(\.id) == [pinned.id])
        #expect(store.blobData(file) == nil)
        let backup = try Data(contentsOf: dir.appendingPathComponent("index.backup.json"))
        #expect(!String(decoding: backup, as: UTF8.self).contains("removed"))
        store.clear(includingPinned: true)
        #expect(store.flush())
        #expect(HistoryStore(baseDir: dir).items.isEmpty)
    }

    @Test func useBumpsRecencyAndPreservesIdentity() throws {
        let dir = try directory()
        defer { try? FileManager.default.removeItem(at: dir) }
        let store = HistoryStore(baseDir: dir)
        let first = text("first")
        store.ingest(first)
        store.ingest(text("second"))
        store.markUsed(first)
        #expect(store.items.first?.id == first.id)
        #expect(store.items.first?.useCount == 2)
        #expect(store.flush())
    }

    @Test func corruptedPrimaryRecoversFromBackup() throws {
        let dir = try directory()
        defer { try? FileManager.default.removeItem(at: dir) }
        let store = HistoryStore(baseDir: dir)
        store.ingest(text("recover me"))
        #expect(store.flush())
        try Data("broken JSON".utf8).write(to: dir.appendingPathComponent("index.json"))
        let recovered = HistoryStore(baseDir: dir)
        #expect(recovered.items.first?.text == "recover me")
        #expect(recovered.storageWarning == "storage.recovered")
    }

    @Test func unreadableIndexesAreNeverOverwritten() throws {
        let dir = try directory()
        defer { try? FileManager.default.removeItem(at: dir) }
        let damaged = Data("preserve for recovery".utf8)
        let index = dir.appendingPathComponent("index.json")
        try damaged.write(to: index)
        let store = HistoryStore(baseDir: dir)
        store.ingest(text("in memory"))
        #expect(!store.flush())
        #expect(try Data(contentsOf: index) == damaged)
        #expect(store.storageWarning == "storage.unreadable")
    }

    @Test func rejectsTraversalSymlinksAndInvalidExtensions() throws {
        let dir = try directory()
        defer { try? FileManager.default.removeItem(at: dir) }
        let store = HistoryStore(baseDir: dir)
        let secret = dir.appendingPathComponent("outside.txt")
        try Data("outside".utf8).write(to: secret)
        try FileManager.default.createSymbolicLink(at: store.blobsDir.appendingPathComponent("link.png"), withDestinationURL: secret)
        #expect(store.blobData("../outside.txt") == nil)
        #expect(store.blobData(secret.path) == nil)
        #expect(store.blobData("link.png") == nil)
        #expect(store.blobData("") == nil)
        #expect(store.writeBlob(Data(), ext: "../txt") == nil)
        #expect(store.writeBlob(Data(), ext: "") == nil)
    }

    @Test func historyAndBlobFilesAreOwnerOnly() throws {
        let dir = try directory()
        defer { try? FileManager.default.removeItem(at: dir) }
        let store = HistoryStore(baseDir: dir)
        let blob = try #require(store.writeBlob(Data([1]), ext: "rtf"))
        store.ingest(text("private"))
        #expect(store.flush())
        for url in [dir, store.blobsDir, dir.appendingPathComponent("index.json"),
                    dir.appendingPathComponent("index.backup.json"), store.blobsDir.appendingPathComponent(blob)] {
            let attrs = try FileManager.default.attributesOfItem(atPath: url.path)
            let permissions = try #require(attrs[.posixPermissions] as? NSNumber).intValue
            #expect(permissions & 0o077 == 0)
        }
    }

    @Test func failedSaveDoesNotDeleteReferencedBlobs() throws {
        let dir = try directory()
        defer { try? FileManager.default.removeItem(at: dir) }
        let store = HistoryStore(baseDir: dir)
        let file = try #require(store.writeBlob(Data([7]), ext: "png"))
        let item = ClipItem(kind: .image, imageFile: file, hash: "retained-on-failure")
        store.ingest(item)
        #expect(store.flush())
        // A directory at the backup path simulates a real disk write failure.
        let backup = dir.appendingPathComponent("index.backup.json")
        try FileManager.default.removeItem(at: backup)
        try FileManager.default.createDirectory(at: backup, withIntermediateDirectories: true)
        store.delete(item)
        #expect(!store.flush())
        #expect(store.blobData(file) != nil)
        #expect(store.storageWarning == "storage.failed")
        try FileManager.default.removeItem(at: backup)
        #expect(store.flush())
        #expect(store.blobData(file) == nil)
    }
}
