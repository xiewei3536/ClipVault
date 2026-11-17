import AppKit
import Combine
import Carbon.HIToolbox

/// Registers a system-wide hotkey via Carbon (no special permissions needed).
final class HotkeyManager: ObservableObject {
    static let shared = HotkeyManager()

    var onTrigger: (() -> Void)?
    @Published private(set) var registrationFailed = false

    private var hotKeyRef: EventHotKeyRef?
    private var handlerRef: EventHandlerRef?
    private let hotKeyID = EventHotKeyID(signature: OSType(0x43_56_4C_54) /* 'CVLT' */, id: 1)

    private init() {}

    func registerFromPrefs() {
        register(keyCode: Prefs.shared.hotkeyKeyCode, carbonModifiers: Prefs.shared.hotkeyModifiers)
    }

    func register(keyCode: UInt32, carbonModifiers: UInt32) {
        unregister()
        installHandlerIfNeeded()
        var ref: EventHotKeyRef?
        let status = RegisterEventHotKey(keyCode, carbonModifiers, hotKeyID,
                                         GetApplicationEventTarget(), 0, &ref)
        registrationFailed = status != noErr
        if status == noErr {
            hotKeyRef = ref
        } else {
            Diag.note("Global shortcut registration failed: \(status)")
        }
    }

    func unregister() {
        if let ref = hotKeyRef {
            UnregisterEventHotKey(ref)
            hotKeyRef = nil
        }
    }

    private func installHandlerIfNeeded() {
        guard handlerRef == nil else { return }
        var eventType = EventTypeSpec(eventClass: OSType(kEventClassKeyboard),
                                      eventKind: UInt32(kEventHotKeyPressed))
        let callback: EventHandlerUPP = { _, event, userData in
            guard let userData, let event else { return noErr }
            var hkID = EventHotKeyID()
            GetEventParameter(event, EventParamName(kEventParamDirectObject),
                              EventParamType(typeEventHotKeyID), nil,
                              MemoryLayout<EventHotKeyID>.size, nil, &hkID)
            let manager = Unmanaged<HotkeyManager>.fromOpaque(userData).takeUnretainedValue()
            if hkID.id == manager.hotKeyID.id {
                DispatchQueue.main.async { manager.onTrigger?() }
            }
            return noErr
        }
        InstallEventHandler(GetApplicationEventTarget(), callback, 1, &eventType,
                            Unmanaged.passUnretained(self).toOpaque(), &handlerRef)
    }
}
