import SwiftUI
import AppKit
import UniformTypeIdentifiers

/// Caches source-app icons by bundle ID.
enum AppIconProvider {
    private static let cache = NSCache<NSString, NSImage>()

    static func icon(forBundleID bundleID: String?) -> NSImage? {
        guard let bundleID, !bundleID.isEmpty else { return nil }
        if let cached = cache.object(forKey: bundleID as NSString) { return cached }
        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) else { return nil }
        let icon = NSWorkspace.shared.icon(forFile: url.path)
        icon.size = NSSize(width: 32, height: 32)
        cache.setObject(icon, forKey: bundleID as NSString)
        return icon
    }
}

struct ItemRow: View {
    let item: ClipItem
    let now: Date

    @EnvironmentObject var controller: PanelController
    @EnvironmentObject var store: HistoryStore
    @EnvironmentObject var l10n: L10n
    @State private var hovering = false

    private var isSelected: Bool { controller.selectedID == item.id }

    var body: some View {
        interactiveRow
            .accessibilityElement(children: .contain)
            .accessibilityLabel(item.kind.localizedName + ": " + String(item.previewText.prefix(200)))
            .accessibilityAddTraits(isSelected ? [.isSelected] : [])
            .accessibilityAction(named: Text(tr("action.paste"))) { controller.paste(item) }
            .accessibilityAction(named: Text(tr("action.copy"))) { controller.copyOnly(item) }
            .accessibilityAction(named: Text(tr("action.preview"))) {
                controller.selectedID = item.id
                controller.previewItem = item
            }
            .accessibilityAction(named: Text(tr(item.isPinned ? "action.unpin" : "action.pin"))) {
                controller.togglePin(item)
            }
    }

    private var interactiveRow: some View {
        rowContent
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(isSelected ? Theme.accent.opacity(0.13) : (hovering ? Color.primary.opacity(0.05) : .clear))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(isSelected ? Theme.accent.opacity(0.4) : .clear, lineWidth: 1)
            )
            .contentShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .onHover { h in
                hovering = h
                if h { controller.selectedID = item.id }
            }
            .onTapGesture { controller.paste(item) }
            .contextMenu { contextMenuItems }
            .onDrag { dragProvider() }
            .help(tooltip)
    }

    private var rowContent: some View {
        HStack(alignment: .center, spacing: 12) {
            kindBadge

            VStack(alignment: .leading, spacing: 3.5) {
                contentPreview
                metaLine
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            trailing
        }
    }

    // MARK: - Pieces

    @ViewBuilder
    private var kindBadge: some View {
        if item.kind == .color, let nsColor = item.color {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Color(nsColor: nsColor))
                .frame(width: 34, height: 34)
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(Color.primary.opacity(0.15), lineWidth: 1)
                )
        } else if item.kind == .file, let first = item.filePaths?.first {
            Image(nsImage: NSWorkspace.shared.icon(forFile: first))
                .resizable()
                .frame(width: 34, height: 34)
        } else {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Theme.kindGradient(item.kind))
                .frame(width: 34, height: 34)
                .overlay(
                    Image(systemName: item.kind.symbolName)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.white)
                )
        }
    }

    @ViewBuilder
    private var contentPreview: some View {
        switch item.kind {
        case .image:
            if let img = store.image(named: item.thumbFile ?? item.imageFile) {
                Image(nsImage: img)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(maxHeight: 62, alignment: .leading)
                    .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .strokeBorder(Color.primary.opacity(0.12), lineWidth: 0.5)
                    )
            } else {
                Text(item.previewText)
                    .font(.system(size: 13))
            }
        case .link:
            Text(item.previewText)
                .font(.system(size: 13))
                .foregroundStyle(Theme.kindColor(.link))
                .lineLimit(1)
                .truncationMode(.middle)
        case .color:
            Text(item.previewText)
                .font(.system(size: 13, weight: .medium, design: .monospaced))
                .lineLimit(1)
        default:
            Text(String(item.previewText.prefix(500)).trimmingCharacters(in: .whitespacesAndNewlines))
                .font(.system(size: 13))
                .lineLimit(2)
        }
    }

    private var metaLine: some View {
        HStack(spacing: 5) {
            if let icon = AppIconProvider.icon(forBundleID: item.sourceAppBundleID) {
                Image(nsImage: icon)
                    .resizable()
                    .frame(width: 13, height: 13)
            }
            if let app = item.sourceAppName {
                Text(app)
            }
            Text("·").foregroundStyle(.quaternary)
            Text(l10n.relative(item.lastUsedAt, from: now))
            Text("·").foregroundStyle(.quaternary)
            Text(sizeInfo)
            if item.useCount > 1 {
                Text("·").foregroundStyle(.quaternary)
                HStack(spacing: 2) {
                    Image(systemName: "arrow.counterclockwise")
                        .font(.system(size: 8.5, weight: .bold))
                    Text("\(item.useCount)")
                }
                .foregroundStyle(Theme.accent.opacity(0.85))
            }
            if item.isPinned {
                Image(systemName: "pin.fill")
                    .font(.system(size: 8.5))
                    .foregroundStyle(Theme.accent)
            }
        }
        .font(.system(size: 10.5))
        .foregroundStyle(.secondary)
        .lineLimit(1)
    }

    private var sizeInfo: String {
        switch item.kind {
        case .image:
            if let w = item.pixelWidth, let h = item.pixelHeight { return "\(w)×\(h)" }
            return item.byteCountLabel
        case .file:
            return tr("meta.files", item.filePaths?.count ?? 0)
        default:
            return tr("meta.characters", item.text?.count ?? 0)
        }
    }

    @ViewBuilder
    private var trailing: some View {
        HStack(spacing: 8) {
            if hovering {
                HStack(spacing: 5) {
                    Button { withAnimation(.spring(response: 0.32, dampingFraction: 0.86)) {
                        controller.selectedID = item.id
                        controller.previewItem = item
                    } } label: {
                        Image(systemName: "eye").rowActionStyle()
                    }
                    .buttonStyle(.plain)
                    .help(tr("action.preview"))
                    .accessibilityLabel(tr("action.preview"))

                    Button { controller.copyOnly(item) } label: {
                        Image(systemName: "doc.on.doc").rowActionStyle()
                    }
                    .buttonStyle(.plain)
                    .help(tr("action.copy"))
                    .accessibilityLabel(tr("action.copy"))

                    Button { controller.togglePin(item) } label: {
                        Image(systemName: item.isPinned ? "pin.slash" : "pin")
                            .rowActionStyle(color: item.isPinned ? Theme.accent : .secondary)
                    }
                    .buttonStyle(.plain)
                    .help(item.isPinned ? tr("action.unpin") : tr("action.pin"))
                    .accessibilityLabel(tr(item.isPinned ? "action.unpin" : "action.pin"))

                    Button { controller.delete(item) } label: {
                        Image(systemName: "trash").rowActionStyle(color: .red.opacity(0.85))
                    }
                    .buttonStyle(.plain)
                    .help(tr("action.delete"))
                    .accessibilityLabel(tr("action.delete"))
                }
            }
            if let n = controller.quickIndex(of: item) {
                Text("⌘\(n)")
                    .font(.system(size: 10, weight: .semibold, design: .rounded))
                    .foregroundStyle(.tertiary)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2.5)
                    .background(Capsule().fill(Color.primary.opacity(0.05)))
            }
        }
    }

    @ViewBuilder
    private var contextMenuItems: some View {
        Button(tr("action.paste")) { controller.paste(item) }
        Button(tr("action.pastePlain")) { controller.paste(item, plainOverride: true) }
        Button(tr("action.copy")) { controller.copyOnly(item) }
        Divider()
        Button(item.isPinned ? tr("action.unpin") : tr("action.pin")) { controller.togglePin(item) }
        Button(tr("action.preview")) {
            controller.selectedID = item.id
            controller.previewItem = item
        }
        Divider()
        Button(tr("action.delete"), role: .destructive) { controller.delete(item) }
    }

    private var tooltip: String {
        "\(tr("preview.createdAt")) \(l10n.full(item.createdAt))"
    }

    private func dragProvider() -> NSItemProvider {
        switch item.kind {
        case .image:
            if let data = store.blobData(item.imageFile) {
                let provider = NSItemProvider()
                provider.registerDataRepresentation(forTypeIdentifier: UTType.png.identifier, visibility: .all) { completion in
                    completion(data, nil)
                    return nil
                }
                return provider
            }
        case .file:
            if let path = item.filePaths?.first {
                return NSItemProvider(contentsOf: URL(fileURLWithPath: path)) ?? NSItemProvider()
            }
        default:
            break
        }
        return NSItemProvider(object: (item.text ?? "") as NSString)
    }
}
