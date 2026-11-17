import AppKit
import Carbon.HIToolbox
import ApplicationServices

/// Writes items back to the pasteboard and (optionally) pastes into the previous app.
final class PasteService {
    static let shared = PasteService()
    private init() {}

    /// Validate and prepare content before replacing the user's current clipboard.
    /// Named pasteboards and isolated stores are injectable for regression tests.
    @discardableResult
    func copyToPasteboard(_ item: ClipItem, plainText: Bool,
                          pasteboard pb: NSPasteboard = .general,
                          store: HistoryStore = .shared) -> Bool {
        var objects: [NSPasteboardWriting] = []
        let entry = NSPasteboardItem()
        switch item.kind {
        case .text, .link, .color, .richText:
            guard let text = item.text else { return false }
            entry.setString(text, forType: .string)
            if item.kind == .richText, !plainText, let rtf = store.blobData(item.rtfFile) {
                entry.setData(rtf, forType: .rtf)
            }
            objects = [entry]
        case .image:
            guard let data = store.blobData(item.imageFile),
                  ClipboardMonitor.hasSafeImageDimensions(data) else { return false }
            entry.setData(data, forType: .png)
            if let rep = NSBitmapImageRep(data: data), let tiff = rep.tiffRepresentation {
                entry.setData(tiff, forType: .tiff)
            }
            objects = [entry]
        case .file:
            guard let paths = item.filePaths, !paths.isEmpty,
                  paths.allSatisfy({ FileManager.default.fileExists(atPath: $0) }) else { return false }
            objects = paths.map { URL(fileURLWithPath: $0) as NSURL }
        }
        pb.clearContents()
        guard pb.writeObjects(objects) else { return false }
        pb.setData(Data(), forType: ClipboardMonitor.internalMarker)
        store.markUsed(item)
        return true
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
            Diag.note("AX repair: tccutil reset exit=\(proc.terminationStatus)")
        } catch {
            Diag.note("AX repair: tccutil failed: \(error.localizedDescription)")
        }
        requestAccessibility()
        openAccessibilitySettings()
    }

    /// Never deliver a delayed paste to a different app or with clipboard content
    /// copied after the user selected an item. If focus/modifiers don't settle,
    /// leave the content copied so the user can paste manually instead.
    func sendPasteKeystrokeWhenReady(to target: NSRunningApplication?, clipboardVersion: Int,
                                    deadline: Date = Date().addingTimeInterval(1.5)) {
        guard let target, !target.isTerminated, target.processIdentifier != ProcessInfo.processInfo.processIdentifier,
              NSPasteboard.general.changeCount == clipboardVersion else { return }
        guard Date() < deadline else {
            Diag.note("paste: left copied content intact; focus or modifiers did not settle")
            return
        }
        let held = NSEvent.modifierFlags.intersection([.command, .shift, .option, .control])
        let focused = NSWorkspace.shared.frontmostApplication?.processIdentifier == target.processIdentifier
        if held.isEmpty && focused {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.06) { [weak self] in
                let modifiers = NSEvent.modifierFlags.intersection([.command, .shift, .option, .control])
                guard modifiers.isEmpty,
                      NSWorkspace.shared.frontmostApplication?.processIdentifier == target.processIdentifier,
                      NSPasteboard.general.changeCount == clipboardVersion else { return }
                self?.sendPasteKeystroke()
            }
        } else {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.025) { [weak self] in
                self?.sendPasteKeystrokeWhenReady(to: target, clipboardVersion: clipboardVersion, deadline: deadline)
            }
        }
    }

    private func sendPasteKeystroke() {
        guard isAccessibilityTrusted else { return }
        let source = CGEventSource(stateID: .combinedSessionState)
        let down = CGEvent(keyboardEventSource: source, virtualKey: CGKeyCode(kVK_ANSI_V), keyDown: true)
        let up = CGEvent(keyboardEventSource: source, virtualKey: CGKeyCode(kVK_ANSI_V), keyDown: false)
        down?.flags = .maskCommand
        up?.flags = .maskCommand
        down?.post(tap: .cghidEventTap)
        up?.post(tap: .cghidEventTap)
    }
}
