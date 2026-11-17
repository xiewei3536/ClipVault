# Changelog

## 1.1.0 — 2026-11-17

### A calmer workspace
- Redesigned light and dark panels with a compact brand header, focused search field, live capture status, category counts, clearer empty states, and more legible keyboard hints.
- Pause/resume capture from the panel, menu bar, or Settings. Pausing persists across restarts; clipboard changes made during a pause are not captured on resume.
- Multi-word search matches across content, source applications, bundle identifiers, and full file paths, ignoring case, accents, and character width.
- Cached search results, grouping, and quick-paste indexes avoid repeated whole-history scans during row rendering. Selection and previews stay synchronized with live changes.
- Added VoiceOver names/actions, reduced-transparency support, and reduced-motion panel presentation.

### Safer history and pasting
- Flush pending writes before quitting; save the index atomically and maintain a local mirror backup for corruption recovery.
- Leave unreadable indexes untouched rather than overwriting them with an empty history; show actionable storage warnings.
- Restrict history directories and new index/blob files to the current user. Reject blob path traversal and symbolic links.
- Delete retired blobs only after both indexes have committed, preserving blobs shared with retained items.
- Preserve distinct rich-text formatting during deduplication; maintain recency and usage counts without publishing transient empty selections.
- Apply history-limit changes immediately, preserving pinned items.
- Keep the current clipboard intact when a source file/image is unavailable. Only auto-paste if the intended app still has focus, modifiers have been released, and clipboard contents have not changed.
- Correct Option-Return to always mean plain-text paste, preserve IME candidate handling and modified-arrow text editing, and report global-shortcut registration failures.
- Bound image decode dimensions and image-cache memory; reject malformed HEX colors and unsafe saved hotkey values.
- Confirm destructive history clearing from every entry point, with Cancel as the default.

### Developer and release quality
- Snapshot mode always uses disposable data/preferences, even with an existing `CLIPVAULT_DATA_DIR` override, and produces light, dark, paused, search, and empty-state snapshots in three supported languages.
- Added Swift Testing regression suites and `Scripts/check.sh --snapshots`, including a sentinel-database isolation check. Tests run on pushes, pull requests, and before releases.
- Updated Sparkle to 2.10.1; signing-tool downloads now verify a pinned SHA-256 and use a versioned tools directory.
- Hardened version validation, atomic release pushes, and nested code-signature verification; releases require the existing stable signing identity for Accessibility continuity.
- Development builds never access private signing keys unless explicitly requested. CI handles release signing without local Keychain prompts and removes temporary signing material.

## 1.0.3 — 2026-09-07

- Stable code-signing identity and designated requirements to preserve Accessibility permission across updates.
- Improved diagnostics, permission repair, and menu-bar update reminders.
