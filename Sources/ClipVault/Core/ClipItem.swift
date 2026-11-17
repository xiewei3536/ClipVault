import AppKit
import Foundation

enum ClipKind: String, Codable, CaseIterable {
    case text, richText, image, link, file, color

    var symbolName: String {
        switch self {
        case .text:     return "text.alignleft"
        case .richText: return "textformat"
        case .image:    return "photo.fill"
        case .link:     return "link"
        case .file:     return "doc.fill"
        case .color:    return "paintpalette.fill"
        }
    }

    var localizedName: String {
        switch self {
        case .text:     return tr("kind.text")
        case .richText: return tr("kind.richText")
        case .image:    return tr("kind.image")
        case .link:     return tr("kind.link")
        case .file:     return tr("kind.file")
        case .color:    return tr("kind.color")
        }
    }
}

struct ClipItem: Identifiable, Codable, Equatable {
    let id: UUID
    var kind: ClipKind
    /// Plain-text content (text/link/color), or a display name for files.
    var text: String?
    /// File name of stored RTF data (rich text), inside blobs dir.
    var rtfFile: String?
    /// File name of stored PNG (images), inside blobs dir.
    var imageFile: String?
    /// File name of stored thumbnail PNG, inside blobs dir.
    var thumbFile: String?
    /// Absolute paths for copied files.
    var filePaths: [String]?

    var createdAt: Date
    var lastUsedAt: Date
    var useCount: Int
    var isPinned: Bool

    var sourceAppName: String?
    var sourceAppBundleID: String?

    var byteCount: Int
    var pixelWidth: Int?
    var pixelHeight: Int?

    /// Content fingerprint for de-duplication.
    var hash: String

    init(id: UUID = UUID(), kind: ClipKind, text: String? = nil, rtfFile: String? = nil,
         imageFile: String? = nil, thumbFile: String? = nil, filePaths: [String]? = nil,
         createdAt: Date = Date(), sourceAppName: String? = nil, sourceAppBundleID: String? = nil,
         byteCount: Int = 0, pixelWidth: Int? = nil, pixelHeight: Int? = nil, hash: String) {
        self.id = id
        self.kind = kind
        self.text = text
        self.rtfFile = rtfFile
        self.imageFile = imageFile
        self.thumbFile = thumbFile
        self.filePaths = filePaths
        self.createdAt = createdAt
        self.lastUsedAt = createdAt
        self.useCount = 1
        self.isPinned = false
        self.sourceAppName = sourceAppName
        self.sourceAppBundleID = sourceAppBundleID
        self.byteCount = byteCount
        self.pixelWidth = pixelWidth
        self.pixelHeight = pixelHeight
        self.hash = hash
    }

    /// One-line preview used in list rows and search.
    var previewText: String {
        switch kind {
        case .image:
            if let w = pixelWidth, let h = pixelHeight { return "\(w) × \(h) px" }
            return tr("kind.image")
        case .file:
            let names = (filePaths ?? []).map { ($0 as NSString).lastPathComponent }
            return names.joined(separator: ", ")
        default:
            return text ?? ""
        }
    }

    var searchableText: String {
        var parts: [String] = [previewText]
        if let app = sourceAppName { parts.append(app) }
        parts.append(contentsOf: filePaths ?? [])
        if let bundleID = sourceAppBundleID { parts.append(bundleID) }
        parts.append(kind.rawValue)
        parts.append(kind.localizedName)
        return parts.joined(separator: " ").lowercased()
    }

    /// Formatted byte count, e.g. "1.2 MB".
    var byteCountLabel: String {
        ByteCountFormatter.string(fromByteCount: Int64(byteCount), countStyle: .file)
    }

    /// NSColor if this is a color item (#RGB / #RRGGBB / #RRGGBBAA).
    var color: NSColor? {
        guard kind == .color, var hex = text?.trimmingCharacters(in: .whitespacesAndNewlines) else { return nil }
        if hex.hasPrefix("#") { hex.removeFirst() }
        var value: UInt64 = 0
        guard [3, 6, 8].contains(hex.count), hex.allSatisfy({ $0.isASCII && $0.isHexDigit }),
              Scanner(string: hex).scanHexInt64(&value) else { return nil }
        switch hex.count {
        case 3:
            let r = CGFloat((value >> 8) & 0xF) / 15.0
            let g = CGFloat((value >> 4) & 0xF) / 15.0
            let b = CGFloat(value & 0xF) / 15.0
            return NSColor(srgbRed: r, green: g, blue: b, alpha: 1)
        case 6:
            let r = CGFloat((value >> 16) & 0xFF) / 255.0
            let g = CGFloat((value >> 8) & 0xFF) / 255.0
            let b = CGFloat(value & 0xFF) / 255.0
            return NSColor(srgbRed: r, green: g, blue: b, alpha: 1)
        case 8:
            let r = CGFloat((value >> 24) & 0xFF) / 255.0
            let g = CGFloat((value >> 16) & 0xFF) / 255.0
            let b = CGFloat((value >> 8) & 0xFF) / 255.0
            let a = CGFloat(value & 0xFF) / 255.0
            return NSColor(srgbRed: r, green: g, blue: b, alpha: a)
        default:
            return nil
        }
    }
}
