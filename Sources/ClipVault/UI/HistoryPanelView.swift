import SwiftUI
import AppKit

struct HistoryPanelView: View {
    @EnvironmentObject var controller: PanelController
    @EnvironmentObject var store: HistoryStore
    @EnvironmentObject var prefs: Prefs
    @EnvironmentObject var l10n: L10n
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @FocusState private var searchFocused: Bool

    var body: some View {
        ZStack {
            VStack(spacing: 0) {
                header
                Divider().opacity(0.45)
                if let warning = store.storageWarning {
                    notice(tr(warning), symbol: "exclamationmark.triangle.fill", color: .orange)
                } else if prefs.capturePaused {
                    notice(tr("capture.note"), symbol: "pause.circle.fill", color: .orange)
                }
                content
                Divider().opacity(0.45)
                footer
            }
            if let preview = controller.previewItem {
                PreviewOverlay(item: preview)
                    .transition(.opacity)
                    .zIndex(2)
            }
            toastView
        }
        .frame(width: PanelController.panelSize.width, height: PanelController.panelSize.height)
        .background {
            ZStack(alignment: .topLeading) {
                if !reduceTransparency { VisualEffectBackground(material: .popover) }
                Theme.panelBackground(colorScheme).opacity(reduceTransparency ? 1 : 0.96)
                LinearGradient(colors: [Theme.accent.opacity(0.10), .clear, .clear],
                               startPoint: .topLeading, endPoint: .bottomTrailing)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .strokeBorder(LinearGradient(colors: [Color.primary.opacity(0.16), Color.primary.opacity(0.05)],
                                             startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1)
        }
        .onChange(of: controller.searchFocusToken) { _ in searchFocused = true }
        .onAppear { searchFocused = true }
    }

    // MARK: - Header

    private var header: some View {
        VStack(spacing: 12) {
            HStack(spacing: 10) {
                Image(systemName: "doc.on.clipboard.fill")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 36, height: 36)
                    .background(Theme.accentGradient, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                    .shadow(color: Theme.accent.opacity(0.22), radius: 7, y: 3)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text("ClipVault")
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                    Label(tr("panel.subtitle"), systemImage: "lock.shield")
                        .font(.system(size: 10.5))
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button { prefs.capturePaused.toggle() } label: {
                    HStack(spacing: 6) {
                        Image(systemName: prefs.capturePaused ? "pause.circle.fill" : "record.circle")
                        Text(tr(prefs.capturePaused ? "capture.paused" : "capture.active"))
                    }
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(prefs.capturePaused ? Color.orange : Color.green)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background((prefs.capturePaused ? Color.orange : Color.green).opacity(0.09), in: Capsule())
                }
                .buttonStyle(.plain)
                .help(tr(prefs.capturePaused ? "capture.resume" : "capture.pause"))
                .accessibilityLabel(tr(prefs.capturePaused ? "capture.resume" : "capture.pause"))
                Button {
                    controller.hide(reactivatePrevious: false)
                    SettingsWindowController.shared.show()
                } label: {
                    Image(systemName: "slider.horizontal.3")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.secondary)
                        .frame(width: 30, height: 30)
                        .background(Color.primary.opacity(0.045), in: RoundedRectangle(cornerRadius: 9))
                }
                .buttonStyle(.plain)
                .help(tr("menu.settings"))
                .accessibilityLabel(tr("menu.settings"))
            }

            HStack(spacing: 9) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(searchFocused ? Theme.accent : Color.secondary)
                TextField(tr("search.placeholder"), text: $controller.searchText)
                    .textFieldStyle(.plain)
                    .font(.system(size: 14))
                    .focused($searchFocused)
                    .accessibilityLabel(tr("search.placeholder"))
                if !controller.searchText.isEmpty {
                    Button { controller.searchText = "" } label: {
                        Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(tr("search.clear"))
                    .help(tr("search.clear"))
                }
                KeyCap(text: prefs.hotkeyDescription)
                    .help(tr("menu.show"))
            }
            .padding(.horizontal, 12)
            .frame(height: 39)
            .background(Color.primary.opacity(colorScheme == .dark ? 0.045 : 0.025),
                        in: RoundedRectangle(cornerRadius: 11, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .strokeBorder(searchFocused ? Theme.accent.opacity(0.55) : Color.primary.opacity(0.10), lineWidth: 1)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(HistoryFilter.allCases) { filter in
                        FilterChip(filter: filter, count: controller.filterCounts[filter] ?? 0,
                                   isOn: controller.filter == filter) {
                            controller.filter = filter
                        }
                    }
                }
            }
        }
        .padding(.horizontal, 18)
        .padding(.top, 16)
        .padding(.bottom, 12)
    }

    private func notice(_ text: String, symbol: String, color: Color) -> some View {
        HStack(spacing: 7) {
            Image(systemName: symbol).foregroundStyle(color)
            Text(text).foregroundStyle(.secondary).lineLimit(2)
            Spacer(minLength: 0)
        }
        .font(.system(size: 11))
        .padding(.horizontal, 20)
        .padding(.vertical, 8)
        .background(color.opacity(0.05))
    }

    // MARK: - Content

    @ViewBuilder private var content: some View {
        if controller.sections.isEmpty {
            emptyState
        } else {
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 3) {
                        ForEach(controller.sections) { section in
                            HStack(spacing: 7) {
                                if section.id == "pinned" {
                                    Image(systemName: "pin.fill").font(.system(size: 9))
                                }
                                Text(section.title)
                                Text("\(section.items.count)")
                                    .monospacedDigit()
                                    .foregroundStyle(.tertiary)
                            }
                            .font(.system(size: 10.5, weight: .semibold, design: .rounded))
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 22)
                            .padding(.top, 12)
                            .padding(.bottom, 4)
                            .accessibilityAddTraits(.isHeader)
                            ForEach(section.items) { item in
                                ItemRow(item: item, now: controller.now)
                                    .id(item.id)
                                    .padding(.horizontal, 12)
                            }
                        }
                        Spacer(minLength: 10)
                    }
                }
                .onChange(of: controller.selectedID) { id in
                    if let id { proxy.scrollTo(id, anchor: nil) }
                }
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 13) {
            Spacer()
            Image(systemName: emptySymbol)
                .font(.system(size: 32, weight: .light))
                .foregroundStyle(Theme.accentGradient)
                .frame(width: 80, height: 80)
                .background(Theme.accent.opacity(0.08), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                .padding(.bottom, 3)
            Text(tr(emptyTitle))
                .font(.system(size: 17, weight: .semibold, design: .rounded))
            Text(emptyDescription)
                .font(.system(size: 12.5))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 370)
            if !controller.searchText.isEmpty || controller.filter != .all {
                Button(tr("search.reset")) {
                    controller.searchText = ""
                    controller.filter = .all
                }
                .buttonStyle(.bordered)
                .tint(Theme.accent)
            } else if prefs.capturePaused {
                Button(tr("capture.resume")) { prefs.capturePaused = false }
                    .buttonStyle(.borderedProminent)
                    .tint(Theme.accent)
            }
            Spacer()
            Spacer(minLength: 0)
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var emptySymbol: String {
        if !controller.searchText.isEmpty { return "magnifyingglass" }
        if controller.filter != .all { return controller.filter.symbol }
        return prefs.capturePaused ? "pause.circle" : "square.stack.3d.up"
    }

    private var emptyTitle: String {
        if !controller.searchText.isEmpty { return "empty.results" }
        if controller.filter != .all { return "empty.filter" }
        return prefs.capturePaused ? "capture.paused" : "empty.title"
    }

    private var emptyDescription: String {
        if !controller.searchText.isEmpty { return tr("empty.search", controller.searchText) }
        if controller.filter != .all { return tr("empty.filter.note") }
        return tr(prefs.capturePaused ? "capture.note" : "empty.subtitle")
    }

    // MARK: - Footer / toast

    private var footer: some View {
        HStack(spacing: 14) {
            Text(tr("footer.items", controller.filteredItems.count))
                .font(.system(size: 11, weight: .medium, design: .rounded))
                .foregroundStyle(.secondary)
                .monospacedDigit()
            Spacer()
            HintPair(key: "↑↓", label: tr("hint.navigate"))
            HintPair(key: "⏎", label: tr("hint.paste"))
            HintPair(key: "⌥⏎", label: tr("hint.plain"))
            HintPair(key: "Space", label: tr("hint.preview"))
            Spacer()
            Menu {
                Button(tr(prefs.capturePaused ? "capture.resume" : "capture.pause")) { prefs.capturePaused.toggle() }
                Button(tr("menu.clear"), role: .destructive) { HistoryActions.confirmClear(allowPinned: false) }
                Divider()
                Button(tr("menu.quit")) { NSApp.terminate(nil) }
            } label: {
                Image(systemName: "ellipsis.circle").font(.system(size: 15)).foregroundStyle(.secondary)
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .frame(width: 24)
            .accessibilityLabel(tr("menu.more"))
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 11)
        .background(Color.primary.opacity(0.018))
    }

    @ViewBuilder private var toastView: some View {
        if let toast = controller.toast {
            VStack {
                Spacer()
                Text(toast)
                    .font(.system(size: 12.5, weight: .semibold))
                    .padding(.horizontal, 16)
                    .padding(.vertical, 9)
                    .background(.regularMaterial, in: Capsule())
                    .overlay(Capsule().strokeBorder(Color.primary.opacity(0.12), lineWidth: 0.5))
                    .shadow(color: .black.opacity(0.10), radius: 8, y: 3)
                    .padding(.bottom, 52)
            }
            .transition(.opacity)
            .zIndex(3)
            .allowsHitTesting(false)
        }
    }
}

struct FilterChip: View {
    let filter: HistoryFilter
    let count: Int
    let isOn: Bool
    let action: () -> Void
    @EnvironmentObject var l10n: L10n

    var body: some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Image(systemName: filter.symbol).font(.system(size: 10, weight: .semibold))
                Text(filter.label)
                if count > 0 {
                    Text("\(count)")
                        .font(.system(size: 9.5, weight: .medium, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(isOn ? Color.white.opacity(0.8) : Color.secondary)
                }
            }
            .font(.system(size: 11, weight: .semibold, design: .rounded))
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .foregroundStyle(isOn ? Color.white : Color.primary.opacity(0.65))
            .background(Capsule().fill(isOn ? AnyShapeStyle(Theme.accentGradient) : AnyShapeStyle(Color.primary.opacity(0.045))))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(filter.label + ", " + tr("footer.items", count))
        .accessibilityAddTraits(isOn ? [.isSelected] : [])
    }
}
