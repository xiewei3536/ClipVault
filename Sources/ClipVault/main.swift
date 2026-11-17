import AppKit
import SwiftUI
import ApplicationServices
import Combine

final class StatusBarController {
    private var statusItem: NSStatusItem!
    private var pauseSubscription: AnyCancellable?

    init() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let button = statusItem.button {
            let image = NSImage(systemSymbolName: "doc.on.clipboard.fill", accessibilityDescription: "ClipVault")
            image?.isTemplate = true
            button.image = image
            button.target = self
            button.action = #selector(handleClick)
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }
        pauseSubscription = Prefs.shared.$capturePaused.sink { [weak self] paused in
            guard let button = self?.statusItem.button else { return }
            let symbol = paused ? "pause.rectangle" : "doc.on.clipboard.fill"
            let image = NSImage(systemSymbolName: symbol, accessibilityDescription: "ClipVault")
            image?.isTemplate = true
            button.image = image
            button.toolTip = "ClipVault — " + tr(paused ? "capture.paused" : "capture.active")
        }
    }

    @objc private func handleClick() {
        guard let event = NSApp.currentEvent else { return }
        if event.type == .rightMouseUp {
            showMenu()
        } else {
            PanelController.shared.toggle(fromStatusButton: statusItem.button)
        }
    }

    private func showMenu() {
        let menu = NSMenu()
        let showItem = NSMenuItem(title: tr("menu.show"), action: #selector(showPanel), keyEquivalent: "")
        showItem.target = self
        menu.addItem(showItem)
        menu.addItem(.separator())
        let settingsItem = NSMenuItem(title: tr("menu.settings"), action: #selector(openSettings), keyEquivalent: ",")
        settingsItem.target = self
        menu.addItem(settingsItem)
        let updateItem = NSMenuItem(title: tr("update.check"), action: #selector(checkUpdates), keyEquivalent: "")
        updateItem.target = self
        menu.addItem(updateItem)
        let pauseItem = NSMenuItem(title: tr(Prefs.shared.capturePaused ? "capture.resume" : "capture.pause"),
                                   action: #selector(toggleCapture), keyEquivalent: "")
        pauseItem.target = self
        menu.addItem(pauseItem)
        let clearItem = NSMenuItem(title: tr("menu.clear"), action: #selector(clearHistory), keyEquivalent: "")
        clearItem.target = self
        menu.addItem(clearItem)
        menu.addItem(.separator())
        let quitItem = NSMenuItem(title: tr("menu.quit"), action: #selector(quit), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)

        statusItem.menu = menu
        statusItem.button?.performClick(nil)
        statusItem.menu = nil
    }

    @objc private func showPanel() { PanelController.shared.show(fromStatusButton: statusItem.button) }
    @objc private func openSettings() { SettingsWindowController.shared.show() }
    @objc private func checkUpdates() { UpdaterManager.shared.checkForUpdates() }
    @objc private func toggleCapture() { Prefs.shared.capturePaused.toggle() }
    @objc private func clearHistory() { HistoryActions.confirmClear(allowPinned: false) }
    @objc private func quit() { NSApp.terminate(nil) }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusBar: StatusBarController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        NSApp.appearance = Prefs.shared.appearance.nsAppearance

        // Diagnostics for `Scripts/diagnose.sh` (unified log, process == "ClipVault").
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "?"
        Diag.note("ClipVault \(appVersion) (\(build)) launched from \(Bundle.main.bundlePath) — Accessibility trusted: \(PasteService.shared.isAccessibilityTrusted)")

        statusBar = StatusBarController()

        ClipboardMonitor.shared.start()

        HotkeyManager.shared.onTrigger = {
            PanelController.shared.toggle()
        }
        HotkeyManager.shared.registerFromPrefs()

        // Start Sparkle's scheduled update checks.
        _ = UpdaterManager.shared

        seedWelcomeItemIfNeeded()
    }

    func applicationWillTerminate(_ notification: Notification) {
        ClipboardMonitor.shared.stop()
        HotkeyManager.shared.unregister()
        HistoryStore.shared.flush()
    }

    /// First launch: greet the user with one history entry that doubles as a tutorial.
    private func seedWelcomeItemIfNeeded() {
        let key = "didSeedWelcome"
        guard !AppEnvironment.defaults.bool(forKey: key), HistoryStore.shared.items.isEmpty else { return }
        AppEnvironment.defaults.set(true, forKey: key)
        let text = tr("app.tagline") + "  🎉  " + Prefs.shared.hotkeyDescription
        let item = ClipItem(kind: .text, text: text,
                            sourceAppName: tr("app.name"),
                            sourceAppBundleID: Bundle.main.bundleIdentifier,
                            byteCount: text.utf8.count,
                            hash: HistoryStore.hash(of: "clipvault.welcome"))
        HistoryStore.shared.ingest(item)
    }
}

let app = NSApplication.shared
SnapshotMode.runIfRequested()
let delegate = AppDelegate()
app.delegate = delegate
app.run()
