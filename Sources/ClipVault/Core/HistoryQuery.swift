import Foundation

// MARK: - Filters & sections

enum HistoryFilter: String, CaseIterable, Identifiable {
    case all, text, image, link, file, color, pinned
    var id: String { rawValue }

    var label: String { tr("filter.\(rawValue)") }

    var symbol: String {
        switch self {
        case .all:    return "square.grid.2x2"
        case .text:   return "text.alignleft"
        case .image:  return "photo"
        case .link:   return "link"
        case .file:   return "doc"
        case .color:  return "paintpalette"
        case .pinned: return "pin"
        }
    }

    func matches(_ item: ClipItem) -> Bool {
        switch self {
        case .all:    return true
        case .text:   return item.kind == .text || item.kind == .richText
        case .image:  return item.kind == .image
        case .link:   return item.kind == .link
        case .file:   return item.kind == .file
        case .color:  return item.kind == .color
        case .pinned: return item.isPinned
        }
    }
}

struct HistorySection: Identifiable {
    let id: String
    let title: String
    let items: [ClipItem]
}

/// A cached search document avoids repeatedly scanning large clipboard strings
/// while SwiftUI renders rows, shortcuts, selection and footer counts.
struct HistorySearchIndex {
    private struct Document {
        let item: ClipItem
        let language: AppLanguage
        let text: String

        func matches(_ other: ClipItem, language: AppLanguage) -> Bool {
            self.language == language && item.kind == other.kind && item.text == other.text
                && item.filePaths == other.filePaths && item.sourceAppName == other.sourceAppName
                && item.sourceAppBundleID == other.sourceAppBundleID
        }
    }

    private var documents: [UUID: Document] = [:]

    mutating func update(_ items: [ClipItem]) {
        let language = L10n.shared.effective
        var next: [UUID: Document] = [:]
        next.reserveCapacity(items.count)
        for item in items {
            if let cached = documents[item.id], cached.matches(item, language: language) {
                next[item.id] = cached
            } else {
                next[item.id] = Document(item: item, language: language, text: Self.normalize(item.searchableText))
            }
        }
        documents = next
    }

    func matching(_ items: [ClipItem], query: String) -> [ClipItem] {
        let terms = Self.normalize(query).split(whereSeparator: { $0.isWhitespace }).map(String.init)
        guard !terms.isEmpty else { return items }
        return items.filter { item in
            guard let document = documents[item.id] else { return false }
            return terms.allSatisfy { document.text.contains($0) }
        }
    }

    static func normalize(_ string: String) -> String {
        string.folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive],
                       locale: Locale(identifier: "en_US_POSIX"))
    }
}

enum HistoryGrouping {
    static func sections(for items: [ClipItem], filter: HistoryFilter,
                         now: Date = Date(), calendar: Calendar = .current) -> [HistorySection] {
        if filter == .pinned {
            return items.isEmpty ? [] : [HistorySection(id: "pinned", title: tr("section.pinned"), items: items)]
        }
        var buckets: [String: [ClipItem]] = [:]
        let startOfToday = calendar.startOfDay(for: now)
        let yesterday = calendar.date(byAdding: .day, value: -1, to: startOfToday) ?? startOfToday
        let week = calendar.date(byAdding: .day, value: -7, to: startOfToday) ?? startOfToday
        for item in items {
            let key: String
            if item.isPinned { key = "pinned" }
            else if item.lastUsedAt >= startOfToday { key = "today" }
            else if item.lastUsedAt >= yesterday { key = "yesterday" }
            else if item.lastUsedAt >= week { key = "week" }
            else { key = "earlier" }
            buckets[key, default: []].append(item)
        }
        return [("pinned", "pinned"), ("today", "today"), ("yesterday", "yesterday"),
                ("week", "thisWeek"), ("earlier", "earlier")].compactMap { id, key in
            guard let items = buckets[id], !items.isEmpty else { return nil }
            return HistorySection(id: id, title: tr("section.\(key)"), items: items)
        }
    }
}
