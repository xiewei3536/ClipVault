import AppKit
import Combine
import CryptoKit

/// Main-thread history model with serialized, atomic disk persistence.
final class HistoryStore: ObservableObject {
    static let shared = HistoryStore()

    @Published private(set) var items: [ClipItem] = []
    /// Localized at presentation time so switching language also updates warnings.
    @Published private(set) var storageWarning: String?

    let baseDir: URL
    let blobsDir: URL
    private var indexURL: URL { baseDir.appendingPathComponent("index.json") }
    private var backupURL: URL { baseDir.appendingPathComponent("index.backup.json") }

    private let io = DispatchQueue(label: "com.clipvault.store", qos: .utility)
    private var saveWork: DispatchWorkItem?
    private var saveRevision: UInt64 = 0
    private var pendingGarbage = Set<String>()
    private let imageCache = NSCache<NSString, NSImage>()
    private let historyLimit: () -> Int
    private let saveDelay: TimeInterval
    private var isRecoveryReadOnly = false

    /// Explicit directories make regression tests independent of the user's database.
    init(baseDir: URL = AppEnvironment.dataDirectory,
         historyLimit: @escaping () -> Int = { Prefs.shared.historyLimit },
         saveDelay: TimeInterval = 0.8) {
        self.baseDir = baseDir
        self.blobsDir = baseDir.appendingPathComponent("Blobs", isDirectory: true)
        self.historyLimit = historyLimit
        self.saveDelay = saveDelay
        imageCache.countLimit = 128
        imageCache.totalCostLimit = 32 * 1024 * 1024
        do {
            try FileManager.default.createDirectory(at: blobsDir, withIntermediateDirectories: true,
                                                    attributes: [.posixPermissions: 0o700])
            for directory in [baseDir, blobsDir] {
                try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: directory.path)
            }
        } catch {
            storageWarning = "storage.failed"
            Diag.note("History directory unavailable: \(error.localizedDescription)")
        }
        load()
    }

    // MARK: - Load / save

    private func load() {
        let fm = FileManager.default
        for url in [indexURL, backupURL] where fm.fileExists(atPath: url.path) {
            try? fm.setAttributes([.posixPermissions: 0o600], ofItemAtPath: url.path)
        }
        guard fm.fileExists(atPath: indexURL.path) || fm.fileExists(atPath: backupURL.path) else { return }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        for url in [indexURL, backupURL] {
            do {
                let decoded = try decoder.decode([ClipItem].self, from: Data(contentsOf: url))
                // A damaged index must not create duplicate SwiftUI identities.
                var ids = Set<UUID>()
                items = decoded.filter { ids.insert($0.id).inserted }
                if url == backupURL {
                    storageWarning = "storage.recovered"
                    Diag.note("History recovered from its local backup")
                }
                return
            } catch {
                // Do not log clipboard contents or the decoder's payload.
                Diag.note("History index could not be decoded\(url == backupURL ? " (backup)" : "")")
            }
        }
        // Never overwrite an unreadable database with an empty one. The files
        // remain available for manual recovery; capture stays in memory only.
        isRecoveryReadOnly = true
        storageWarning = "storage.unreadable"
    }

    func scheduleSave() {
        guard !isRecoveryReadOnly else { return }
        saveWork?.cancel()
        saveRevision &+= 1
        let revision = saveRevision
        let snapshot = items
        let garbage = pendingGarbage
        let work = DispatchWorkItem { [weak self] in
            guard let self else { return }
            let success = self.persist(snapshot, garbage: garbage)
            DispatchQueue.main.async { [weak self] in
                guard let self, self.saveRevision == revision else { return }
                if success { self.pendingGarbage.subtract(garbage) }
                if self.storageWarning != "storage.recovered" {
                    self.storageWarning = success ? nil : "storage.failed"
                }
            }
        }
        saveWork = work
        io.asyncAfter(deadline: .now() + saveDelay, execute: work)
    }

    /// Drains outstanding writes before quitting, taking snapshots, or replacing the app.
    @discardableResult
    func flush() -> Bool {
        saveWork?.cancel()
        saveWork = nil
        saveRevision &+= 1
        guard !isRecoveryReadOnly else { return false }
        let snapshot = items
        let garbage = pendingGarbage
        let success = io.sync { persist(snapshot, garbage: garbage) }
        if success { pendingGarbage.subtract(garbage) }
        if storageWarning != "storage.recovered" { storageWarning = success ? nil : "storage.failed" }
        return success
    }

    private func persist(_ snapshot: [ClipItem], garbage: Set<String>) -> Bool {
        do {
            let encoder = JSONEncoder()
            encoder.dateEncodingStrategy = .iso8601
            encoder.outputFormatting = [.sortedKeys]
            let data = try encoder.encode(snapshot)
            try writePrivate(data, to: indexURL)
            // The backup mirrors the latest committed state, not deleted history.
            try writePrivate(data, to: backupURL)
            // Delete blobs only AFTER both indexes stop referring to them.
            let live = Set(snapshot.flatMap(\.blobNames))
            for name in garbage.subtracting(live) {
                if let url = blobURL(name) { try? FileManager.default.removeItem(at: url) }
            }
            return true
        } catch {
            Diag.note("History save failed: \(error.localizedDescription)")
            return false
        }
    }

    private func writePrivate(_ data: Data, to url: URL) throws {
        // .atomic preserves the old index if writing runs out of disk space.
        try data.write(to: url, options: .atomic)
        try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: url.path)
    }

    // MARK: - Mutations

    func ingest(_ item: ClipItem) {
        var next = items
        var retired: [ClipItem] = []
        if let idx = next.firstIndex(where: { $0.hash == item.hash && $0.kind == item.kind }) {
            var existing = next.remove(at: idx)
            existing.lastUsedAt = Date()
            existing.useCount = existing.useCount < Int.max ? existing.useCount + 1 : Int.max
            existing.sourceAppName = item.sourceAppName ?? existing.sourceAppName
            existing.sourceAppBundleID = item.sourceAppBundleID ?? existing.sourceAppBundleID
            next.insert(existing, at: 0)
            retired = [item]
        } else {
            // A caller may re-import an edited item carrying the same identity.
            retired = next.filter { $0.id == item.id }
            next.removeAll { $0.id == item.id }
            next.insert(item, at: 0)
        }
        commit(next, retiring: retired)
    }

    func markUsed(_ item: ClipItem) {
        var next = items
        guard let idx = next.firstIndex(where: { $0.id == item.id }) else { return }
        var used = next.remove(at: idx)
        used.lastUsedAt = Date()
        used.useCount = used.useCount < Int.max ? used.useCount + 1 : Int.max
        next.insert(used, at: 0)
        commit(next)
    }

    func togglePin(_ item: ClipItem) {
        var next = items
        guard let idx = next.firstIndex(where: { $0.id == item.id }) else { return }
        next[idx].isPinned.toggle()
        commit(next)
    }

    func delete(_ item: ClipItem) {
        var next = items
        guard let idx = next.firstIndex(where: { $0.id == item.id }) else { return }
        let removed = next.remove(at: idx)
        commit(next, retiring: [removed])
    }

    func clear(includingPinned: Bool) {
        let removed = items.filter { includingPinned || !$0.isPinned }
        commit(items.filter { !includingPinned && $0.isPinned }, retiring: removed)
    }

    func applyHistoryLimit() { commit(items) }

    /// Publish exactly once per mutation. Intermediate remove/insert publications
    /// used to invalidate selection and rebuild every search document twice.
    private func commit(_ next: [ClipItem], retiring: [ClipItem] = []) {
        let limit = max(10, historyLimit())
        var kept: [ClipItem] = []
        var removed = retiring
        var unpinnedCount = 0
        for item in next {
            if !item.isPinned && unpinnedCount >= limit {
                removed.append(item)
            } else {
                kept.append(item)
                if !item.isPinned { unpinnedCount += 1 }
            }
        }
        items = kept
        let live = Set(kept.flatMap(\.blobNames))
        for name in removed.flatMap(\.blobNames) where !live.contains(name) {
            pendingGarbage.insert(name)
            imageCache.removeObject(forKey: name as NSString)
        }
        scheduleSave()
    }

    // MARK: - Blobs

    /// Reject traversal and symlinks, even if a hand-edited index contains them.
    private func blobURL(_ name: String) -> URL? {
        guard !name.isEmpty, name != ".", name != "..",
              name == (name as NSString).lastPathComponent, !name.contains("\\") else { return nil }
        let url = blobsDir.appendingPathComponent(name)
        if (try? url.resourceValues(forKeys: [.isSymbolicLinkKey]).isSymbolicLink) == true { return nil }
        return url
    }

    func writeBlob(_ data: Data, ext: String) -> String? {
        guard !isRecoveryReadOnly, !ext.isEmpty, ext.allSatisfy({ $0.isASCII && $0.isLetter }) else { return nil }
        let name = UUID().uuidString + "." + ext
        do {
            try io.sync { try writePrivate(data, to: blobsDir.appendingPathComponent(name)) }
            return name
        } catch {
            storageWarning = "storage.failed"
            Diag.note("Clipboard blob could not be saved")
            return nil
        }
    }

    func blobData(_ name: String?) -> Data? {
        guard let name, let url = blobURL(name) else { return nil }
        return try? Data(contentsOf: url)
    }

    func image(named name: String?) -> NSImage? {
        guard let name, let url = blobURL(name) else { return nil }
        if let cached = imageCache.object(forKey: name as NSString) { return cached }
        guard let image = NSImage(contentsOf: url) else { return nil }
        let pixels = image.representations.first.map { Double($0.pixelsWide) * Double($0.pixelsHigh) } ?? 0
        let cost = Int(min(Double(32 * 1024 * 1024), max(0, pixels * 4)))
        imageCache.setObject(image, forKey: name as NSString, cost: cost)
        return image
    }

    // MARK: - Stats / hashing

    func storageUsage() -> Int64 {
        guard let files = FileManager.default.enumerator(at: baseDir,
            includingPropertiesForKeys: [.isRegularFileKey, .fileAllocatedSizeKey], options: [.skipsHiddenFiles]) else { return 0 }
        var total: Int64 = 0
        for case let url as URL in files {
            if let values = try? url.resourceValues(forKeys: [.isRegularFileKey, .fileAllocatedSizeKey]), values.isRegularFile == true {
                total += Int64(values.fileAllocatedSize ?? 0)
            }
        }
        return total
    }

    static func hash(of data: Data) -> String {
        SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }

    static func hash(of string: String) -> String { hash(of: Data(string.utf8)) }
}

extension ClipItem {
    var blobNames: [String] { [rtfFile, imageFile, thumbFile].compactMap { $0 } }
}
