import AppKit

/// All entry points use the same confirmation, with Cancel as the safe default.
enum HistoryActions {
    static func confirmClear(allowPinned: Bool) {
        PanelController.shared.hide(reactivatePrevious: false)
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.messageText = tr("data.clear.title")
        alert.informativeText = tr("data.clear.message")
        alert.alertStyle = .warning
        alert.addButton(withTitle: tr("data.cancel"))
        alert.addButton(withTitle: tr("data.clear.unpinned"))
        if allowPinned { alert.addButton(withTitle: tr("data.clear.all")) }
        switch alert.runModal() {
        case .alertSecondButtonReturn: HistoryStore.shared.clear(includingPinned: false)
        case .alertThirdButtonReturn where allowPinned: HistoryStore.shared.clear(includingPinned: true)
        default: break
        }
    }
}
