import AppKit
import Carbon.HIToolbox
import ApplicationServices

/// Writes items back to the pasteboard and (optionally) pastes into the previous app.
final class PasteService {
    static let shared = PasteService()
    private init() {}

    /// Puts the item's content on the general pasteboard.
    func copyToPasteboard(_ item: ClipItem, plainText: Bool) {
        let pb = NSPasteboard.general
        pb.clearContents()

        switch item.kind {
        case .text, .link, .color:
            pb.setString(item.text ?? "", forType: .string)
        case .richText:
            if !plainText, let rtf = HistoryStore.shared.blobData(item.rtfFile) {
                pb.setData(rtf, forType: .rtf)
            }
            pb.setString(item.text ?? "", forType: .string)
        case .image:
            if let data = HistoryStore.shared.blobData(item.imageFile) {
                pb.setData(data, forType: .png)
                if let rep = NSBitmapImageRep(data: data),
                   let tiff = rep.tiffRepresentation {
                    pb.setData(tiff, forType: .tiff)
                }
            }
        case .file:
            let urls = (item.filePaths ?? []).map { URL(fileURLWithPath: $0) as NSURL }
            if !urls.isEmpty {
                pb.writeObjects(urls)
            } else {
                pb.setString(item.text ?? "", forType: .string)
            }
        }
        // Mark as our own write so the monitor doesn't duplicate it,
        // but bump usage stats ourselves.
        pb.setData(Data(), forType: ClipboardMonitor.internalMarker)
        HistoryStore.shared.markUsed(item)
    }

    var isAccessibilityTrusted: Bool {
        AXIsProcessTrusted()
    }

    /// Prompts the system Accessibility dialog (once) and returns current state.
    @discardableResult
    func requestAccessibility() -> Bool {
        let key = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
        let options = [key: true] as CFDictionary
        return AXIsProcessTrustedWithOptions(options)
    }

    func openAccessibilitySettings() {
        let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!
        NSWorkspace.shared.open(url)
    }

    /// One-click fix for the "toggle is on but nothing works" state.
    ///
    /// macOS binds an Accessibility grant to the app's code signature. When the
    /// binary changes (update / rebuild) the old record silently stops matching
    /// while System Settings still shows it enabled. We clear our own record,
    /// ask the system to register the *current* build (this re-adds ClipVault
    /// to the list, switched off) and open the pane so the user just flips it.
    func repairAccessibility() {
        let bundleID = Bundle.main.bundleIdentifier ?? "com.clipvault.app"
        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: "/usr/bin/tccutil")
        proc.arguments = ["reset", "Accessibility", bundleID]
        proc.standardOutput = FileHandle.nullDevice
        proc.standardError = FileHandle.nullDevice
        do {
            try proc.run()
            proc.waitUntilExit()
            NSLog("ClipVault AX repair: tccutil reset exit=\(proc.terminationStatus)")
        } catch {
            NSLog("ClipVault AX repair: tccutil failed: \(error.localizedDescription)")
        }
        requestAccessibility()
        openAccessibilitySettings()
    }

    /// Waits until the user has released all physical modifier keys
    /// (⇧⌘ from the hotkey, ⌥ from ⌥⏎ …), then sends ⌘V. Otherwise the
    /// held modifiers would merge into the synthetic event and the target
    /// app would see ⇧⌘V / ⌥⌘V instead of a plain paste.
    func sendPasteKeystrokeWhenReady(deadline: Date = Date().addingTimeInterval(1.0)) {
        let held = NSEvent.modifierFlags.intersection([.command, .shift, .option, .control])
        if held.isEmpty || Date() > deadline {
            // Tiny grace period so the key window handoff completes.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.06) { [weak self] in
                self?.sendPasteKeystroke()
            }
        } else {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.025) { [weak self] in
                self?.sendPasteKeystrokeWhenReady(deadline: deadline)
            }
        }
    }

    /// Sends ⌘V to the frontmost application.
    func sendPasteKeystroke() {
        guard isAccessibilityTrusted else {
            NSLog("ClipVault paste: skipped ⌘V — Accessibility not trusted")
            return
        }
        let src = CGEventSource(stateID: .combinedSessionState)
        let keyDown = CGEvent(keyboardEventSource: src, virtualKey: CGKeyCode(kVK_ANSI_V), keyDown: true)
        let keyUp = CGEvent(keyboardEventSource: src, virtualKey: CGKeyCode(kVK_ANSI_V), keyDown: false)
        keyDown?.flags = .maskCommand
        keyUp?.flags = .maskCommand
        keyDown?.post(tap: .cghidEventTap)
        keyUp?.post(tap: .cghidEventTap)
    }
}
