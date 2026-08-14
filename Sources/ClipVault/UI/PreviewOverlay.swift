import SwiftUI
import AppKit

/// Space-bar quick preview with full metadata (exact timestamps, source, size).
struct PreviewOverlay: View {
    let item: ClipItem

    @EnvironmentObject var controller: PanelController
    @EnvironmentObject var store: HistoryStore
    @EnvironmentObject var l10n: L10n

    var body: some View {
        ZStack {
            Rectangle()
                .fill(.ultraThinMaterial)
                .onTapGesture {
                    withAnimation(.easeOut(duration: 0.15)) { controller.previewItem = nil }
                }

            VStack(spacing: 0) {
                headerBar
                Divider().opacity(0.4)
                ScrollView {
                    contentBody
                        .padding(18)
                }
                Divider().opacity(0.4)
                metadataGrid
                actionBar
            }
            .frame(width: 620, height: 460)
            .background(
                ZStack {
                    VisualEffectBackground(material: .sheet)
                    Color.primary.opacity(0.02)
                }
            )
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.14), lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.25), radius: 30, y: 12)
        }
    }

    private var headerBar: some View {
        HStack(spacing: 10) {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(Theme.kindGradient(item.kind))
                .frame(width: 26, height: 26)
                .overlay(
                    Image(systemName: item.kind.symbolName)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.white)
                )
            Text(item.kind.localizedName)
                .font(.system(size: 14, weight: .semibold, design: .rounded))
            if item.isPinned {
                Image(systemName: "pin.fill")
                    .font(.system(size: 10))
                    .foregroundStyle(Theme.accent)
            }
            Spacer()
            Button {
                withAnimation(.easeOut(duration: 0.15)) { controller.previewItem = nil }
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(.secondary)
                    .frame(width: 24, height: 24)
                    .background(Circle().fill(Color.primary.opacity(0.07)))
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }

    @ViewBuilder
    private var contentBody: some View {
        switch item.kind {
        case .image:
            if let img = store.image(named: item.imageFile) {
                Image(nsImage: img)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(maxWidth: .infinity, maxHeight: 240)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .strokeBorder(Color.primary.opacity(0.12), lineWidth: 0.5)
                    )
            }
        case .color:
            VStack(spacing: 12) {
                if let nsColor = item.color {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(Color(nsColor: nsColor))
                        .frame(height: 120)
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .strokeBorder(Color.primary.opacity(0.15), lineWidth: 1)
                        )
                    if let rgb = rgbLabel(nsColor) {
                        Text(rgb)
                            .font(.system(size: 12, design: .monospaced))
                            .foregroundStyle(.secondary)
                    }
                }
                Text(item.text ?? "")
                    .font(.system(size: 18, weight: .semibold, design: .monospaced))
                    .textSelection(.enabled)
            }
        case .file:
            VStack(alignment: .leading, spacing: 8) {
                ForEach(item.filePaths ?? [], id: \.self) { path in
                    HStack(spacing: 8) {
                        Image(nsImage: NSWorkspace.shared.icon(forFile: path))
                            .resizable()
                            .frame(width: 28, height: 28)
                        VStack(alignment: .leading, spacing: 1) {
                            Text((path as NSString).lastPathComponent)
                                .font(.system(size: 12.5, weight: .medium))
                            Text(path)
                                .font(.system(size: 10.5))
                                .foregroundStyle(.tertiary)
                                .lineLimit(1)
                                .truncationMode(.middle)
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        default:
            Text(item.text ?? "")
                .font(.system(size: 13))
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var metadataGrid: some View {
        Grid(alignment: .leading, horizontalSpacing: 24, verticalSpacing: 6) {
            GridRow {
                metaCell(label: tr("preview.createdAt"), value: l10n.full(item.createdAt), symbol: "clock")
                metaCell(label: tr("preview.lastUsed"),
                         value: "\(l10n.full(item.lastUsedAt)) · \(tr("meta.usedTimes", item.useCount))",
                         symbol: "arrow.counterclockwise")
            }
            GridRow {
                metaCell(label: tr("preview.source"), value: item.sourceAppName ?? "—", symbol: "app.badge")
                if item.kind == .image, let w = item.pixelWidth, let h = item.pixelHeight {
                    metaCell(label: tr("preview.dimensions"), value: "\(w) × \(h) px · \(item.byteCountLabel)", symbol: "ruler")
                } else {
                    metaCell(label: tr("preview.size"), value: item.byteCountLabel, symbol: "externaldrive")
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }

    private func metaCell(label: String, value: String, symbol: String) -> some View {
        HStack(spacing: 7) {
            Image(systemName: symbol)
                .font(.system(size: 11))
                .foregroundStyle(Theme.accent.opacity(0.8))
                .frame(width: 14)
            VStack(alignment: .leading, spacing: 1) {
                Text(label)
                    .font(.system(size: 9.5, weight: .semibold))
                    .foregroundStyle(.tertiary)
                    .textCase(.uppercase)
                Text(value)
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(.secondary)
            }
        }
        .gridColumnAlignment(.leading)
    }

    private var actionBar: some View {
        HStack(spacing: 10) {
            if item.kind == .link, let url = URL(string: item.text ?? "") {
                Button {
                    NSWorkspace.shared.open(url)
                    controller.hide(reactivatePrevious: false)
                } label: {
                    Label(tr("kind.link"), systemImage: "safari")
                        .font(.system(size: 12, weight: .semibold))
                }
                .buttonStyle(.bordered)
            }
            Spacer()
            Button {
                controller.copyOnly(item)
            } label: {
                Label(tr("action.copy"), systemImage: "doc.on.doc")
                    .font(.system(size: 12, weight: .semibold))
            }
            .buttonStyle(.bordered)

            Button {
                controller.paste(item)
            } label: {
                Label(tr("action.paste"), systemImage: "arrow.down.doc.fill")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 4)
            }
            .buttonStyle(.borderedProminent)
            .tint(Theme.accent)
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 14)
    }

    private func rgbLabel(_ color: NSColor) -> String? {
        guard let c = color.usingColorSpace(.sRGB) else { return nil }
        let r = Int(round(c.redComponent * 255))
        let g = Int(round(c.greenComponent * 255))
        let b = Int(round(c.blueComponent * 255))
        return "RGB(\(r), \(g), \(b))"
    }
}
