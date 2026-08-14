import AppKit
import Sparkle

/// Sparkle auto-update wiring. Checks GitHub Releases (appcast.xml) daily,
/// notifies the user when a new version is available, and can download &
/// install updates automatically.
final class UpdaterManager {
    static let shared = UpdaterManager()

    private let controller: SPUStandardUpdaterController

    /// Sparkle only works inside a real .app bundle — stay dormant in
    /// dev runs (`swift run`, snapshots, --check-ax).
    private let canUpdate = Bundle.main.bundleIdentifier != nil

    private init() {
        controller = SPUStandardUpdaterController(startingUpdater: canUpdate,
                                                  updaterDelegate: nil,
                                                  userDriverDelegate: nil)
    }

    var updater: SPUUpdater { controller.updater }

    /// User-triggered check (menu item / About tab button).
    func checkForUpdates() {
        guard canUpdate else { return }
        NSApp.activate(ignoringOtherApps: true)
        controller.checkForUpdates(nil)
    }

    /// When true, updates download & install silently in the background.
    var automaticallyDownloadsUpdates: Bool {
        get { updater.automaticallyDownloadsUpdates }
        set { updater.automaticallyDownloadsUpdates = newValue }
    }
}
