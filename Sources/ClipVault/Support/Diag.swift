import Foundation
import os

/// Diagnostics that land in the unified log (NSLog output from a
/// LaunchServices-launched app does not reliably show up there).
/// Read with `Scripts/diagnose.sh` or
/// `log show --predicate 'subsystem == "com.clipvault.app"'`.
enum Diag {
    private static let logger = Logger(subsystem: "com.clipvault.app", category: "diag")

    static func note(_ message: String) {
        logger.notice("\(message, privacy: .public)")
    }
}
