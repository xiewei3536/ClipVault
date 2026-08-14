import SwiftUI
import AppKit
import UniformTypeIdentifiers

struct HistoryPanelView: View {
    @EnvironmentObject var controller: PanelController
    @EnvironmentObject var store: HistoryStore
    @EnvironmentObject var prefs: Prefs
    @EnvironmentObject var l10n: L10n

    @FocusState private var searchFocused: Bool

    var body: some View {
        ZStack {
            VStack(spacing: 0) {
                header
                Divider().opacity(0.4)
                content
                Divider().opacity(0.4)
                footer
            }

            if let preview = controller.previewItem {
                PreviewOverlay(item: preview)
                    .transition(.asymmetric(insertion: .opacity.combined(with: .scale(scale: 0.97)),
                                            removal: .opacity))
                    .zIndex(2)
            }

            toastView
        }
        .frame(width: PanelController.panelSize.width, height: PanelController.panelSize.height)
        .background(
            ZStack {
                VisualEffectBackground(material: .popover)
                Theme.accent.opacity(0.045)
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(
                    LinearGradient(colors: [Color.primary.opacity(0.16), Color.primary.opacity(0.05)],
                                   startPoint: .top, endPoint: .bottom),
                    lineWidth: 1
                )
        )
        .onChange(of: controller.searchFocusToken) { _ in
            searchFocused = true
        }
        .onAppear { searchFocused = true }
    }

    // MARK: - Header

    private var header: some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Theme.accentGradient)
                TextField(tr("search.placeholder"), text: $controller.searchText)
                    .textFieldStyle(.plain)
                    .font(.system(size: 16))
                    .focused($searchFocused)
                if !controller.searchText.isEmpty {
                    Button {
                        controller.searchText = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 13))
                            .foregroundStyle(.tertiary)
                    }
                    .buttonStyle(.plain)
                }
                Text(Prefs.shared.hotkeyDescription)
                    .font(.system(size: 10.5, weight: .semibold, design: .rounded))
                    .foregroundStyle(.tertiary)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(Color.primary.opacity(0.05)))
            }
            .padding(.horizontal, 18)
            .padding(.top, 16)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(HistoryFilter.allCases) { f in
                        FilterChip(filter: f, isOn: controller.filter == f) {
                            withAnimation(.spring(response: 0.25, dampingFraction: 0.9)) {
                                controller.filter = f
                            }
                        }
                    }
                }
                .padding(.horizontal, 18)
            }
            .padding(.bottom, 10)
        }
    }

    // MARK: - Content

    @ViewBuilder
    private var content: some View {
        let sections = controller.sections
        if sections.isEmpty {
            emptyState
        } else {
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 2, pinnedViews: []) {
                        ForEach(sections) { section in
                            Text(section.title)
                                .font(.system(size: 11, weight: .bold, design: .rounded))
                                .foregroundStyle(.tertiary)
                                .textCase(.uppercase)
                                .padding(.horizontal, 22)
                                .padding(.top, 12)
                                .padding(.bottom, 4)
                            ForEach(section.items) { item in
                                ItemRow(item: item, now: controller.now)
                                    .id(item.id)
                                    .padding(.horizontal, 12)
                            }
                        }
                        Spacer(minLength: 10)
                    }
                }
                .onChange(of: controller.selectedID) { newValue in
                    if let newValue {
                        withAnimation(.easeOut(duration: 0.12)) {
                            proxy.scrollTo(newValue, anchor: nil)
                        }
                    }
                }
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 14) {
            Spacer()
            ZStack {
                Circle()
                    .fill(Theme.accentGradient.opacity(0.12))
                    .frame(width: 96, height: 96)
                Image(systemName: controller.searchText.isEmpty ? "sparkles.rectangle.stack" : "magnifyingglass")
                    .font(.system(size: 40, weight: .medium))
                    .foregroundStyle(Theme.accentGradient)
            }
            if controller.searchText.isEmpty {
                Text(tr("empty.title"))
                    .font(.system(size: 17, weight: .semibold, design: .rounded))
                Text(tr("empty.subtitle"))
                    .font(.system(size: 12.5))
                    .foregroundStyle(.secondary)
            } else {
                Text(tr("empty.search", controller.searchText))
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Spacer()
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Footer

    private var footer: some View {
        HStack(spacing: 14) {
            Text(tr("footer.items", controller.filteredItems.count))
                .font(.system(size: 11, weight: .medium, design: .rounded))
                .foregroundStyle(.secondary)

            Spacer()

            HintPair(key: "↑↓", label: tr("hint.navigate"))
            HintPair(key: "⏎", label: tr("hint.paste"))
            HintPair(key: "⌥⏎", label: tr("hint.plain"))
            HintPair(key: "Space", label: tr("hint.preview"))
            HintPair(key: "⎋", label: tr("hint.close"))

            Spacer()

            Menu {
                Button(tr("menu.settings")) {
                    controller.hide(reactivatePrevious: false)
                    SettingsWindowController.shared.show()
                }
                Divider()
                Button(tr("menu.clear")) {
                    HistoryStore.shared.clear(includingPinned: false)
                }
                Divider()
                Button(tr("menu.quit")) {
                    NSApp.terminate(nil)
                }
            } label: {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 13))
                    .foregroundStyle(.secondary)
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .frame(width: 26)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 10)
    }

    // MARK: - Toast

    @ViewBuilder
    private var toastView: some View {
        if let toast = controller.toast {
            VStack {
                Spacer()
                HStack(spacing: 6) {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                    Text(toast)
                        .font(.system(size: 12.5, weight: .semibold))
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(.regularMaterial, in: Capsule())
                .overlay(Capsule().strokeBorder(Color.primary.opacity(0.1), lineWidth: 0.5))
                .padding(.bottom, 52)
            }
            .transition(.move(edge: .bottom).combined(with: .opacity))
            .zIndex(3)
            .allowsHitTesting(false)
        }
    }
}

// MARK: - Filter chip

struct FilterChip: View {
    let filter: HistoryFilter
    let isOn: Bool
    let action: () -> Void
    @EnvironmentObject var l10n: L10n

    var body: some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Image(systemName: filter.symbol)
                    .font(.system(size: 10, weight: .semibold))
                Text(filter.label)
                    .font(.system(size: 11.5, weight: .semibold, design: .rounded))
            }
            .padding(.horizontal, 11)
            .padding(.vertical, 5.5)
            .foregroundStyle(isOn ? Color.white : Color.primary.opacity(0.65))
            .background(
                Capsule().fill(isOn ? AnyShapeStyle(Theme.accentGradient) : AnyShapeStyle(Color.primary.opacity(0.06)))
            )
        }
        .buttonStyle(.plain)
    }
}
