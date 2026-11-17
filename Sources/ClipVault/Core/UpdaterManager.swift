import AppKit
import Sparkle

/// Sparkle auto-update wiring. Checks GitHub Releases (appcast.xml) daily,
/// notifies the user when a new version is available, and can download &
/// install updates automatically.
final class UpdaterManager: NSObject, SPUStandardUserDriverDelegate {
    static let shared = UpdaterManager()

    private var controller: SPUStandardUpdaterController!

    /// Sparkle only works inside a real .app bundle — stay dormant in
    /// dev runs (`swift run`, snapshots).
    private let canUpdate = !AppEnvironment.isSnapshot && Bundle.main.bundleURL.pathExtension == "app"

    private override init() {
        super.init()
        controller = SPUStandardUpdaterController(startingUpdater: canUpdate,
                                                  updaterDelegate: nil,
                                                  userDriverDelegate: self)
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

    // MARK: - Gentle reminders
    // ClipVault is a menu-bar app without a Dock icon, so a scheduled update
    // alert could open behind other windows unnoticed. Bring it to the front.

    var supportsGentleScheduledUpdateReminders: Bool { true }

    func standardUserDriverWillHandleShowingUpdate(_ handleShowingUpdate: Bool,
                                                   forUpdate update: SUAppcastItem,
                                                   state: SPUUserUpdateState) {
        guard !state.userInitiated else { return }
        Diag.note("update available: \(update.displayVersionString) (\(update.versionString)) — showing alert")
        NSApp.activate(ignoringOtherApps: true)
    }
}
