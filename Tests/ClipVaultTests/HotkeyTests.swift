import Carbon.HIToolbox
import Testing
@testable import ClipVault

struct HotkeyTests {
    @Test func corruptedDefaultsFallBackToSafeShortcut() {
        for (code, modifiers) in [(-1, -1), (Int.max, Int.max), (9, 0), (9, shiftKey)] {
            let shortcut = KeyCodeHelper.validatedHotkey(keyCode: code, modifiers: modifiers)
            #expect(shortcut.keyCode == UInt32(kVK_ANSI_V))
            #expect(shortcut.modifiers == UInt32(cmdKey | shiftKey))
        }
        let absent = KeyCodeHelper.validatedHotkey(keyCode: nil, modifiers: nil)
        #expect(absent.modifiers == UInt32(cmdKey | shiftKey))
    }

    @Test func validModifiedAndFunctionKeysArePreserved() {
        let modified = KeyCodeHelper.validatedHotkey(keyCode: kVK_ANSI_C, modifiers: optionKey | cmdKey)
        #expect(modified.keyCode == UInt32(kVK_ANSI_C))
        #expect(modified.modifiers == UInt32(optionKey | cmdKey))
        let function = KeyCodeHelper.validatedHotkey(keyCode: kVK_F8, modifiers: 0)
        #expect(function.keyCode == UInt32(kVK_F8))
        #expect(function.modifiers == 0)
        #expect(!KeyCodeHelper.isFunctionKey(UInt32(kVK_ANSI_A)))
    }
}
