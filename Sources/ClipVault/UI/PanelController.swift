import AppKit
import SwiftUI
import Combine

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

// MARK: - Panel window

final class KeyablePanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}

// MARK: - Controller

final class PanelController: NSObject, ObservableObject, NSWindowDelegate {
    static let shared = PanelController()

    static let panelSize = NSSize(width: 780, height: 540)

    @Published var searchText: String = "" { didSet { ensureSelection() } }
    @Published var filter: HistoryFilter = .all { didSet { ensureSelection() } }
    @Published var selectedID: UUID?
    @Published var previewItem: ClipItem?
    @Published var toast: String?
    @Published var now: Date = Date()
    /// Incremented every time the panel opens so the view can re-focus search.
    @Published var searchFocusToken: Int = 0

    private(set) var panel: KeyablePanel?
    private var keyMonitor: Any?
    private var nowTimer: Timer?
    private var previousApp: NSRunningApplication?
    private var toastWork: DispatchWorkItem?
    private var isHidingForPaste = false

    var isVisible: Bool { panel?.isVisible ?? false }

    // MARK: - Derived data

    var filteredItems: [ClipItem] {
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return HistoryStore.shared.items.filter { item in
            filter.matches(item) && (q.isEmpty || item.searchableText.contains(q))
        }
    }

    var sections: [HistorySection] {
        let all = filteredItems
        if filter == .pinned {
            return all.isEmpty ? [] : [HistorySection(id: "pinned", title: tr("section.pinned"), items: all)]
        }
        var result: [HistorySection] = []
        let pinned = all.filter(\.isPinned)
        if !pinned.isEmpty {
            result.append(HistorySection(id: "pinned", title: tr("section.pinned"), items: pinned))
        }
        let cal = Calendar.current
        let reference = Date()
        var today: [ClipItem] = [], yesterday: [ClipItem] = [], week: [ClipItem] = [], earlier: [ClipItem] = []
        for item in all where !item.isPinned {
            let d = item.lastUsedAt
            if cal.isDateInToday(d) { today.append(item) }
            else if cal.isDateInYesterday(d) { yesterday.append(item) }
            else if d > reference.addingTimeInterval(-7 * 86400) { week.append(item) }
            else { earlier.append(item) }
        }
        if !today.isEmpty { result.append(HistorySection(id: "today", title: tr("section.today"), items: today)) }
        if !yesterday.isEmpty { result.append(HistorySection(id: "yesterday", title: tr("section.yesterday"), items: yesterday)) }
        if !week.isEmpty { result.append(HistorySection(id: "week", title: tr("section.thisWeek"), items: week)) }
        if !earlier.isEmpty { result.append(HistorySection(id: "earlier", title: tr("section.earlier"), items: earlier)) }
        return result
    }

    var flatItems: [ClipItem] { sections.flatMap(\.items) }

    var selectedItem: ClipItem? {
        flatItems.first { $0.id == selectedID }
    }

    func ensureSelection() {
        let flat = flatItems
        if let selectedID, flat.contains(where: { $0.id == selectedID }) { return }
        selectedID = flat.first?.id
    }

    /// Index badge (⌘1–⌘9) for the first nine visible items.
    func quickIndex(of item: ClipItem) -> Int? {
        guard let idx = flatItems.prefix(9).firstIndex(where: { $0.id == item.id }) else { return nil }
        return idx + 1
    }

    // MARK: - Show / hide

    func toggle(fromStatusButton button: NSStatusBarButton? = nil) {
        if isVisible { hide() } else { show(fromStatusButton: button) }
    }

    func show(fromStatusButton button: NSStatusBarButton? = nil) {
        previousApp = NSWorkspace.shared.frontmostApplication
        buildPanelIfNeeded()
        guard let panel else { return }

        position(panel, under: button)

        searchText = ""
        filter = .all
        previewItem = nil
        now = Date()
        ensureSelection()
        selectedID = flatItems.first?.id
        searchFocusToken += 1

        // Deliberately NOT activating the app: the panel is a non-activating
        // key panel, so the previous app keeps focus and ⌘V lands there directly.
        panel.alphaValue = 0
        panel.makeKeyAndOrderFront(nil)
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.14
            panel.animator().alphaValue = 1
        }

        installKeyMonitor()
        startNowTimer()

        // Second nudge for the search field focus — SwiftUI sometimes needs it
        // when the key window belongs to a non-active app.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) { [weak self] in
            guard let self, self.isVisible else { return }
            self.searchFocusToken += 1
        }
    }

    func hide(reactivatePrevious: Bool = true) {
        guard let panel, panel.isVisible else { return }
        removeKeyMonitor()
        stopNowTimer()
        previewItem = nil
        toast = nil
        panel.orderOut(nil)
        // Only hand focus back if we actually became the active app
        // (e.g. via the settings window); the non-activating panel normally
        // leaves the previous app active the whole time.
        if reactivatePrevious && NSApp.isActive {
            yieldAndActivate(previousApp)
        }
    }

    private func buildPanelIfNeeded() {
        guard panel == nil else { return }
        let rect = NSRect(origin: .zero, size: Self.panelSize)
        let p = KeyablePanel(contentRect: rect,
                             styleMask: [.borderless, .fullSizeContentView, .nonactivatingPanel],
                             backing: .buffered, defer: false)
        p.isFloatingPanel = true
        p.level = .floating
        p.collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary]
        p.isOpaque = false
        p.backgroundColor = .clear
        p.hasShadow = true
        p.isMovableByWindowBackground = true
        p.hidesOnDeactivate = false
        p.becomesKeyOnlyIfNeeded = false
        p.delegate = self

        let root = HistoryPanelView()
            .environmentObject(self)
            .environmentObject(HistoryStore.shared)
            .environmentObject(Prefs.shared)
            .environmentObject(L10n.shared)
        p.contentView = NSHostingView(rootView: root)
        panel = p
    }

    private func position(_ panel: NSPanel, under button: NSStatusBarButton?) {
        let size = Self.panelSize
        if let button, let btnWindow = button.window, let screen = btnWindow.screen {
            let btnRect = btnWindow.convertToScreen(button.convert(button.bounds, to: nil))
            var x = btnRect.midX - size.width / 2
            let visible = screen.visibleFrame
            x = min(max(x, visible.minX + 12), visible.maxX - size.width - 12)
            let top = btnRect.minY - 8
            panel.setFrame(NSRect(x: x, y: top - size.height, width: size.width, height: size.height), display: true)
        } else {
            let screen = NSScreen.main ?? NSScreen.screens.first
            guard let visible = screen?.visibleFrame else { return }
            let x = visible.midX - size.width / 2
            let top = visible.maxY - visible.height * 0.16
            panel.setFrame(NSRect(x: x, y: top - size.height, width: size.width, height: size.height), display: true)
        }
    }

    func windowDidResignKey(_ notification: Notification) {
        guard !isHidingForPaste else { return }
        hide(reactivatePrevious: false)
    }

    // MARK: - Actions

    func paste(_ item: ClipItem, plainOverride: Bool? = nil) {
        let plain = plainOverride ?? Prefs.shared.plainTextByDefault
        PasteService.shared.copyToPasteboard(item, plainText: plain)
        if Prefs.shared.playSound { NSSound(named: "Pop")?.play() }

        let target = previousApp
        isHidingForPaste = true
        hide(reactivatePrevious: false)
        isHidingForPaste = false

        guard Prefs.shared.autoPaste else { return }
        guard PasteService.shared.isAccessibilityTrusted else {
            Diag.note("paste: Accessibility not trusted for \(Bundle.main.bundlePath) — showing guidance")
            showAccessibilityAlert()
            return
        }

        // Normally the previous app is still active (non-activating panel) and
        // the keystroke can be sent right away. If we somehow became active
        // (settings window etc.), yield activation back first.
        if NSApp.isActive, let target {
            yieldAndActivate(target)
        }
        Diag.note("paste: sending ⌘V to \(target?.localizedName ?? "?")")
        PasteService.shared.sendPasteKeystrokeWhenReady()
    }

    private func yieldAndActivate(_ app: NSRunningApplication?) {
        guard let app else { return }
        if #available(macOS 14.0, *) {
            NSApp.yieldActivation(to: app)
        }
        app.activate()
    }

    /// Copies without closing the panel (hover button).
    func copyOnly(_ item: ClipItem) {
        PasteService.shared.copyToPasteboard(item, plainText: false)
        if Prefs.shared.playSound { NSSound(named: "Pop")?.play() }
        flashToast(tr("toast.copied"))
    }

    func togglePin(_ item: ClipItem) {
        HistoryStore.shared.togglePin(item)
        ensureSelection()
    }

    func delete(_ item: ClipItem) {
        let flat = flatItems
        if item.id == selectedID,
           let idx = flat.firstIndex(where: { $0.id == item.id }) {
            let next = idx + 1 < flat.count ? flat[idx + 1] : (idx > 0 ? flat[idx - 1] : nil)
            selectedID = next?.id
        }
        if previewItem?.id == item.id { previewItem = nil }
        HistoryStore.shared.delete(item)
        ensureSelection()
    }

    func moveSelection(by delta: Int) {
        let flat = flatItems
        guard !flat.isEmpty else { return }
        guard let current = flat.firstIndex(where: { $0.id == selectedID }) else {
            selectedID = flat.first?.id
            return
        }
        let next = (current + delta + flat.count) % flat.count
        selectedID = flat[next].id
        if previewItem != nil { previewItem = flat[next] }
    }

    func togglePreview() {
        if previewItem != nil {
            previewItem = nil
        } else if let item = selectedItem {
            previewItem = item
        }
    }

    func flashToast(_ message: String) {
        toastWork?.cancel()
        withAnimation(.spring(response: 0.3)) { toast = message }
        let work = DispatchWorkItem { [weak self] in
            withAnimation(.easeOut(duration: 0.25)) { self?.toast = nil }
        }
        toastWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.3, execute: work)
    }

    private func showAccessibilityAlert() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            NSApp.activate(ignoringOtherApps: true)
            let alert = NSAlert()
            alert.messageText = tr("ax.title")
            alert.informativeText = tr("ax.message")
            alert.addButton(withTitle: tr("ax.open"))
            alert.addButton(withTitle: tr("ax.later"))
            alert.alertStyle = .informational
            if alert.runModal() == .alertFirstButtonReturn {
                // Clears any stale grant from a previous build, re-registers this
                // build with the system and opens the Accessibility pane.
                PasteService.shared.repairAccessibility()
            }
        }
    }

    // MARK: - Keyboard

    private func installKeyMonitor() {
        removeKeyMonitor()
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self, let panel = self.panel, event.window === panel else { return event }
            return self.handleKey(event) ? nil : event
        }
    }

    private func removeKeyMonitor() {
        if let keyMonitor { NSEvent.removeMonitor(keyMonitor) }
        keyMonitor = nil
    }

    private func handleKey(_ event: NSEvent) -> Bool {
        let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)

        switch event.keyCode {
        case 53: // Esc
            if previewItem != nil { withAnimation(.easeOut(duration: 0.15)) { previewItem = nil } }
            else if !searchText.isEmpty { searchText = "" }
            else { hide() }
            return true
        case 125: moveSelection(by: 1); return true   // ↓
        case 126: moveSelection(by: -1); return true  // ↑
        case 36, 76: // Return / Enter
            if let item = selectedItem {
                paste(item, plainOverride: flags.contains(.option) ? !Prefs.shared.plainTextByDefault : nil)
            }
            return true
        case 49: // Space → preview (only when not typing in search)
            if searchText.isEmpty {
                withAnimation(.spring(response: 0.32, dampingFraction: 0.86)) { togglePreview() }
                return true
            }
            return false
        case 51: // Delete
            if flags.contains(.command), let item = selectedItem {
                delete(item)
                return true
            }
            return false
        default:
            break
        }

        if flags.contains(.command), let chars = event.charactersIgnoringModifiers {
            switch chars {
            case "1"..."9":
                if let n = Int(chars), n - 1 < flatItems.count {
                    paste(flatItems[n - 1])
                }
                return true
            case "p":
                if let item = selectedItem { togglePin(item) }
                return true
            case ",":
                hide(reactivatePrevious: false)
                SettingsWindowController.shared.show()
                return true
            case "f":
                searchFocusToken += 1
                return true
            default:
                break
            }
        }
        return false
    }

    // MARK: - Clock for relative timestamps

    private func startNowTimer() {
        stopNowTimer()
        nowTimer = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { [weak self] _ in
            self?.now = Date()
        }
    }

    private func stopNowTimer() {
        nowTimer?.invalidate()
        nowTimer = nil
    }
}
