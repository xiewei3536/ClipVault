import AppKit
import Combine
import Carbon.HIToolbox
import ServiceManagement

enum AppAppearance: String, CaseIterable, Identifiable {
    case system, light, dark
    var id: String { rawValue }

    var nsAppearance: NSAppearance? {
        switch self {
        case .system: return nil
        case .light:  return NSAppearance(named: .aqua)
        case .dark:   return NSAppearance(named: .darkAqua)
        }
    }

    var label: String {
        switch self {
        case .system: return tr("appearance.system")
        case .light:  return tr("appearance.light")
        case .dark:   return tr("appearance.dark")
        }
    }
}

/// User preferences, persisted in UserDefaults.
final class Prefs: ObservableObject {
    static let shared = Prefs()
    private let d = AppEnvironment.defaults

    @Published var historyLimit: Int {
        didSet {
            d.set(historyLimit, forKey: "historyLimit")
            HistoryStore.shared.applyHistoryLimit()
        }
    }
    @Published var capturePaused: Bool {
        didSet { d.set(capturePaused, forKey: "capturePaused") }
    }
    @Published var autoPaste: Bool {
        didSet { d.set(autoPaste, forKey: "autoPaste") }
    }
    @Published var plainTextByDefault: Bool {
        didSet { d.set(plainTextByDefault, forKey: "plainTextByDefault") }
    }
    @Published var playSound: Bool {
        didSet { d.set(playSound, forKey: "playSound") }
    }
    @Published var ignoreConcealed: Bool {
        didSet { d.set(ignoreConcealed, forKey: "ignoreConcealed") }
    }
    @Published var appearance: AppAppearance {
        didSet {
            d.set(appearance.rawValue, forKey: "appearance")
            NSApp.appearance = appearance.nsAppearance
        }
    }
    @Published var hotkeyKeyCode: UInt32 {
        didSet { d.set(Int(hotkeyKeyCode), forKey: "hotkeyKeyCode") }
    }
    @Published var hotkeyModifiers: UInt32 {  // Carbon modifier mask
        didSet { d.set(Int(hotkeyModifiers), forKey: "hotkeyModifiers") }
    }
    @Published var launchAtLogin: Bool {
        didSet {
            d.set(launchAtLogin, forKey: "launchAtLogin")
            applyLaunchAtLogin()
        }
    }

    private init() {
        historyLimit = min(10000, max(10, d.object(forKey: "historyLimit") as? Int ?? 500))
        capturePaused = d.bool(forKey: "capturePaused")
        autoPaste = d.object(forKey: "autoPaste") as? Bool ?? true
        plainTextByDefault = d.object(forKey: "plainTextByDefault") as? Bool ?? false
        playSound = d.object(forKey: "playSound") as? Bool ?? false
        ignoreConcealed = d.object(forKey: "ignoreConcealed") as? Bool ?? true
        appearance = AppAppearance(rawValue: d.string(forKey: "appearance") ?? "") ?? .system
        let hotkey = KeyCodeHelper.validatedHotkey(keyCode: d.object(forKey: "hotkeyKeyCode") as? Int,
                                                   modifiers: d.object(forKey: "hotkeyModifiers") as? Int)
        hotkeyKeyCode = hotkey.keyCode
        hotkeyModifiers = hotkey.modifiers
        launchAtLogin = d.object(forKey: "launchAtLogin") as? Bool ?? false
    }

    private func applyLaunchAtLogin() {
        guard Bundle.main.bundleIdentifier != nil else { return }
        do {
            if launchAtLogin {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            NSLog("Launch-at-login toggle failed: \(error.localizedDescription)")
        }
    }

    /// Human-readable hotkey, e.g. "⇧⌘V".
    var hotkeyDescription: String {
        KeyCodeHelper.description(keyCode: hotkeyKeyCode, carbonModifiers: hotkeyModifiers)
    }
}

// MARK: - Key code helpers

enum KeyCodeHelper {
    static func isFunctionKey(_ code: UInt32) -> Bool {
        [kVK_F1, kVK_F2, kVK_F3, kVK_F4, kVK_F5, kVK_F6, kVK_F7, kVK_F8, kVK_F9, kVK_F10,
         kVK_F11, kVK_F12, kVK_F13, kVK_F14, kVK_F15, kVK_F16, kVK_F17, kVK_F18, kVK_F19, kVK_F20]
            .contains(Int(code))
    }

    /// Corrupt defaults must not crash UInt32 conversion or register an ordinary
    /// unmodified typing key as a system-wide shortcut.
    static func validatedHotkey(keyCode: Int?, modifiers: Int?) -> (keyCode: UInt32, modifiers: UInt32) {
        let fallback = (UInt32(kVK_ANSI_V), UInt32(cmdKey | shiftKey))
        guard let code = keyCode, (0...127).contains(code),
              let raw = modifiers, let mods = UInt32(exactly: raw) else { return fallback }
        let allowed = mods & UInt32(cmdKey | controlKey | optionKey | shiftKey)
        guard allowed & UInt32(cmdKey | controlKey | optionKey) != 0 || isFunctionKey(UInt32(code)) else { return fallback }
        return (UInt32(code), allowed)
    }

    static func carbonModifiers(from flags: NSEvent.ModifierFlags) -> UInt32 {
        var mods: UInt32 = 0
        if flags.contains(.command) { mods |= UInt32(cmdKey) }
        if flags.contains(.shift)   { mods |= UInt32(shiftKey) }
        if flags.contains(.option)  { mods |= UInt32(optionKey) }
        if flags.contains(.control) { mods |= UInt32(controlKey) }
        return mods
    }

    static func modifierSymbols(carbonModifiers mods: UInt32) -> String {
        var s = ""
        if mods & UInt32(controlKey) != 0 { s += "⌃" }
        if mods & UInt32(optionKey) != 0  { s += "⌥" }
        if mods & UInt32(shiftKey) != 0   { s += "⇧" }
        if mods & UInt32(cmdKey) != 0     { s += "⌘" }
        return s
    }

    static func description(keyCode: UInt32, carbonModifiers: UInt32) -> String {
        modifierSymbols(carbonModifiers: carbonModifiers) + keyName(keyCode)
    }

    static func keyName(_ keyCode: UInt32) -> String {
        let special: [Int: String] = [
            kVK_Return: "⏎", kVK_Tab: "⇥", kVK_Space: "Space", kVK_Delete: "⌫",
            kVK_Escape: "⎋", kVK_ForwardDelete: "⌦", kVK_Home: "↖", kVK_End: "↘",
            kVK_PageUp: "⇞", kVK_PageDown: "⇟", kVK_LeftArrow: "←", kVK_RightArrow: "→",
            kVK_UpArrow: "↑", kVK_DownArrow: "↓",
            kVK_F1: "F1", kVK_F2: "F2", kVK_F3: "F3", kVK_F4: "F4", kVK_F5: "F5",
            kVK_F6: "F6", kVK_F7: "F7", kVK_F8: "F8", kVK_F9: "F9", kVK_F10: "F10",
            kVK_F11: "F11", kVK_F12: "F12",
        ]
        if let name = special[Int(keyCode)] { return name }

        // Fixed ANSI map — immune to the active input source (e.g. Zhuyin/Pinyin).
        let ansi: [Int: String] = [
            kVK_ANSI_A: "A", kVK_ANSI_B: "B", kVK_ANSI_C: "C", kVK_ANSI_D: "D",
            kVK_ANSI_E: "E", kVK_ANSI_F: "F", kVK_ANSI_G: "G", kVK_ANSI_H: "H",
            kVK_ANSI_I: "I", kVK_ANSI_J: "J", kVK_ANSI_K: "K", kVK_ANSI_L: "L",
            kVK_ANSI_M: "M", kVK_ANSI_N: "N", kVK_ANSI_O: "O", kVK_ANSI_P: "P",
            kVK_ANSI_Q: "Q", kVK_ANSI_R: "R", kVK_ANSI_S: "S", kVK_ANSI_T: "T",
            kVK_ANSI_U: "U", kVK_ANSI_V: "V", kVK_ANSI_W: "W", kVK_ANSI_X: "X",
            kVK_ANSI_Y: "Y", kVK_ANSI_Z: "Z",
            kVK_ANSI_0: "0", kVK_ANSI_1: "1", kVK_ANSI_2: "2", kVK_ANSI_3: "3",
            kVK_ANSI_4: "4", kVK_ANSI_5: "5", kVK_ANSI_6: "6", kVK_ANSI_7: "7",
            kVK_ANSI_8: "8", kVK_ANSI_9: "9",
            kVK_ANSI_Minus: "-", kVK_ANSI_Equal: "=", kVK_ANSI_LeftBracket: "[",
            kVK_ANSI_RightBracket: "]", kVK_ANSI_Backslash: "\\", kVK_ANSI_Semicolon: ";",
            kVK_ANSI_Quote: "'", kVK_ANSI_Comma: ",", kVK_ANSI_Period: ".",
            kVK_ANSI_Slash: "/", kVK_ANSI_Grave: "`",
        ]
        if let name = ansi[Int(keyCode)] { return name }

        // Last resort: translate via the current keyboard layout.
        guard let source = TISCopyCurrentKeyboardLayoutInputSource()?.takeRetainedValue(),
              let layoutData = TISGetInputSourceProperty(source, kTISPropertyUnicodeKeyLayoutData) else {
            return "Key\(keyCode)"
        }
        let data = Unmanaged<CFData>.fromOpaque(layoutData).takeUnretainedValue() as Data
        var deadKeyState: UInt32 = 0
        var chars = [UniChar](repeating: 0, count: 4)
        var length = 0
        let status = data.withUnsafeBytes { (ptr: UnsafeRawBufferPointer) -> OSStatus in
            let layout = ptr.bindMemory(to: UCKeyboardLayout.self).baseAddress!
            return UCKeyTranslate(layout, UInt16(keyCode), UInt16(kUCKeyActionDisplay), 0,
                                  UInt32(LMGetKbdType()), UInt32(kUCKeyTranslateNoDeadKeysBit),
                                  &deadKeyState, chars.count, &length, &chars)
        }
        guard status == noErr, length > 0 else { return "Key\(keyCode)" }
        return String(utf16CodeUnits: chars, count: length).uppercased()
    }
}
