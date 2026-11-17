import Foundation

/// Developer tools must never open the user's clipboard database or preferences.
enum AppEnvironment {
    static let isSnapshot = CommandLine.arguments.contains("--snapshot")
    private static let snapshotSuite = "com.clipvault.snapshot.\(UUID().uuidString)"

    static let defaults: UserDefaults = {
        guard isSnapshot else { return .standard }
        let defaults = UserDefaults(suiteName: snapshotSuite)!
        let args = CommandLine.arguments
        let language = args.firstIndex(of: "--language").flatMap { index in
            index + 1 < args.count ? args[index + 1] : nil
        } ?? "en"
        defaults.register(defaults: ["clipvault.language": language])
        return defaults
    }()

    static let dataDirectory: URL = {
        if isSnapshot {
            return FileManager.default.temporaryDirectory
                .appendingPathComponent("ClipVault-Snapshot-\(UUID().uuidString)", isDirectory: true)
        }
        if let override = ProcessInfo.processInfo.environment["CLIPVAULT_DATA_DIR"], !override.isEmpty {
            return URL(fileURLWithPath: override, isDirectory: true)
        }
        return FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
            .appendingPathComponent("ClipVault", isDirectory: true)
    }()

    static func cleanUpSnapshot() {
        guard isSnapshot else { return }
        defaults.removePersistentDomain(forName: snapshotSuite)
        try? FileManager.default.removeItem(at: dataDirectory)
    }
}
