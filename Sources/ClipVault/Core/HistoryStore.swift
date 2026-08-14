import AppKit
import Combine
import CryptoKit

/// Owns the clipboard history: in-memory list + on-disk persistence.
final class HistoryStore: ObservableObject {
    static let shared = HistoryStore()

    @Published private(set) var items: [ClipItem] = []

    let baseDir: URL
    let blobsDir: URL
    private var indexURL: URL { baseDir.appendingPathComponent("index.json") }

    private let io = DispatchQueue(label: "com.clipvault.store", qos: .utility)
    private var saveWork: DispatchWorkItem?
    private let imageCache = NSCache<NSString, NSImage>()

    private init() {
        if let override = ProcessInfo.processInfo.environment["CLIPVAULT_DATA_DIR"] {
            baseDir = URL(fileURLWithPath: override, isDirectory: true)
        } else {
            let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
            baseDir = appSupport.appendingPathComponent("ClipVault", isDirectory: true)
        }
        blobsDir = baseDir.appendingPathComponent("Blobs", isDirectory: true)
        try? FileManager.default.createDirectory(at: blobsDir, withIntermediateDirectories: true)
        load()
    }

    // MARK: - Load / save

    private func load() {
        guard let data = try? Data(contentsOf: indexURL) else { return }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        if let decoded = try? decoder.decode([ClipItem].self, from: data) {
            items = decoded
        }
    }

    func scheduleSave() {
        saveWork?.cancel()
        let snapshot = items
        let work = DispatchWorkItem { [weak self] in
            guard let self else { return }
            let encoder = JSONEncoder()
            encoder.dateEncodingStrategy = .iso8601
            encoder.outputFormatting = [.sortedKeys]
            if let data = try? encoder.encode(snapshot) {
                try? data.write(to: self.indexURL, options: .atomic)
            }
        }
        saveWork = work
        io.asyncAfter(deadline: .now() + 0.8, execute: work)
    }

    // MARK: - Mutations

    /// Insert a freshly captured item; bumps an existing duplicate instead.
    func ingest(_ item: ClipItem) {
        if let idx = items.firstIndex(where: { $0.hash == item.hash }) {
            var existing = items.remove(at: idx)
            existing.lastUsedAt = Date()
            existing.useCount += 1
            existing.sourceAppName = item.sourceAppName ?? existing.sourceAppName
            existing.sourceAppBundleID = item.sourceAppBundleID ?? existing.sourceAppBundleID
            items.insert(existing, at: 0)
            // New capture may carry blobs we no longer need.
            deleteBlobs(of: item)
        } else {
            items.insert(item, at: 0)
            trimOverflow()
        }
        scheduleSave()
    }

    func markUsed(_ item: ClipItem) {
        guard let idx = items.firstIndex(where: { $0.id == item.id }) else { return }
        items[idx].lastUsedAt = Date()
        items[idx].useCount += 1
        scheduleSave()
    }

    func togglePin(_ item: ClipItem) {
        guard let idx = items.firstIndex(where: { $0.id == item.id }) else { return }
        items[idx].isPinned.toggle()
        scheduleSave()
    }

    func delete(_ item: ClipItem) {
        guard let idx = items.firstIndex(where: { $0.id == item.id }) else { return }
        let removed = items.remove(at: idx)
        deleteBlobs(of: removed)
        scheduleSave()
    }

    /// Clears history. `includingPinned == false` keeps pinned items.
    func clear(includingPinned: Bool) {
        let (kept, removed) = items.stablePartition { includingPinned ? false : $0.isPinned }
        items = kept
        removed.forEach(deleteBlobs(of:))
        scheduleSave()
    }

    private func trimOverflow() {
        let limit = max(10, Prefs.shared.historyLimit)
        var unpinnedCount = items.filter { !$0.isPinned }.count
        guard unpinnedCount > limit else { return }
        for idx in stride(from: items.count - 1, through: 0, by: -1) {
            guard unpinnedCount > limit else { break }
            if !items[idx].isPinned {
                let removed = items.remove(at: idx)
                deleteBlobs(of: removed)
                unpinnedCount -= 1
            }
        }
    }

    private func deleteBlobs(of item: ClipItem) {
        let names = [item.rtfFile, item.imageFile, item.thumbFile].compactMap { $0 }
        guard !names.isEmpty else { return }
        let dir = blobsDir
        io.async {
            for name in names {
                try? FileManager.default.removeItem(at: dir.appendingPathComponent(name))
            }
        }
        imageCache.removeObject(forKey: (item.imageFile ?? "") as NSString)
        imageCache.removeObject(forKey: (item.thumbFile ?? "") as NSString)
    }

    // MARK: - Blob helpers

    func writeBlob(_ data: Data, ext: String) -> String {
        let name = UUID().uuidString + "." + ext
        try? data.write(to: blobsDir.appendingPathComponent(name), options: .atomic)
        return name
    }

    func blobData(_ name: String?) -> Data? {
        guard let name else { return nil }
        return try? Data(contentsOf: blobsDir.appendingPathComponent(name))
    }

    func image(named name: String?) -> NSImage? {
        guard let name else { return nil }
        if let cached = imageCache.object(forKey: name as NSString) { return cached }
        guard let img = NSImage(contentsOf: blobsDir.appendingPathComponent(name)) else { return nil }
        imageCache.setObject(img, forKey: name as NSString)
        return img
    }

    // MARK: - Stats

    func storageUsage() -> Int64 {
        var total: Int64 = 0
        for dir in [baseDir, blobsDir] {
            guard let files = try? FileManager.default.contentsOfDirectory(
                at: dir, includingPropertiesForKeys: [.totalFileAllocatedSizeKey], options: [.skipsSubdirectoryDescendants]
            ) else { continue }
            for f in files {
                let values = try? f.resourceValues(forKeys: [.totalFileAllocatedSizeKey])
                total += Int64(values?.totalFileAllocatedSize ?? 0)
            }
        }
        return total
    }

    // MARK: - Hashing

    static func hash(of data: Data) -> String {
        SHA256.hash(data: data).compactMap { String(format: "%02x", $0) }.joined()
    }

    static func hash(of string: String) -> String {
        hash(of: Data(string.utf8))
    }
}

private extension Array {
    /// Returns (kept, removed) keeping order.
    func stablePartition(keepIf keep: (Element) -> Bool) -> ([Element], [Element]) {
        var kept: [Element] = [], removed: [Element] = []
        for e in self { keep(e) ? kept.append(e) : removed.append(e) }
        return (kept, removed)
    }
}
