<div align="center">

<img src="Resources/AppIcon.iconset/icon_256x256.png" width="120" alt="ClipVault icon">

# ClipVault

**Your clipboard, remembered beautifully.**

A gorgeous, native clipboard history manager for macOS.
Universal Binary — runs natively on both **Apple Silicon (M-series)** and **Intel**. Requires macOS 13+.

**English** · [繁體中文](README.zh-TW.md) · [简体中文](README.zh-CN.md)

![Platform](https://img.shields.io/badge/platform-macOS%2013%2B-blue)
![Arch](https://img.shields.io/badge/arch-arm64%20%7C%20x86__64-purple)
![Swift](https://img.shields.io/badge/Swift-5.9-orange)
![License](https://img.shields.io/badge/license-MIT-green)

<img src="docs/screenshots/panel-dark-en.png" width="760" alt="ClipVault main panel">

</div>

## What’s new in 1.1

- **A calmer workspace** — refreshed light/dark panels, category counts, live capture status, clearer empty states, and accessible controls.
- **Pause when you need privacy** — pause/resume from the panel, menu bar, or Settings. Copies made while paused are not imported when you resume.
- **Find clips faster** — multi-word search across content, source apps, and full file paths; case-, accent-, and width-insensitive matching with cached results.
- **Safer by default** — atomic history saves, shutdown flushing, local backup recovery, owner-only storage, confirmed clearing, and safeguards against pasting into the wrong app.

See [CHANGELOG.md](CHANGELOG.md) for the full release notes.

## ✨ Features

- 📋 **Complete clipboard history** — plain text, rich text (RTF), images, files, links and hex colors are captured automatically
- 🕐 **Clear time records** — every item keeps its *copied-at* time, *last-used* time and *use count*; the list is grouped into Today / Yesterday / This Week / Earlier, with full timestamps on hover and in preview
- ⌨️ **Global hotkey** — summon the panel anywhere with `⇧⌘V` (fully customizable)
- ⚡ **Instant paste** — click or press `⏎` to paste straight into the app you were using; `⌘1`–`⌘9` pastes the first nine items; `⌥⏎` pastes as plain text
- 🔍 **Instant search & smart categories** — type to filter; links and hex colors (with live swatches) are detected automatically
- 📌 **Pinboard** — pin favorites to the top, they survive every cleanup
- 👁 **Quick preview** — press `Space` for a Quick-Look-style preview with full metadata
- 🌐 **Your language** — English, Traditional Chinese and Simplified Chinese, switchable at runtime (or follow the system)
- 🔄 **Automatic updates** — powered by Sparkle: the app checks for new releases, notifies you, and can download & install updates automatically
- 🎨 **Refined UI** — frosted-glass panel, gradient accents, light & dark mode, source-app icons, drag & drop out of the panel
- 🔒 **Privacy first** — skips content marked confidential by password managers; everything is stored 100% locally
- ♻️ **Smart dedup** — re-copying identical content merges it to the top and bumps its use count instead of creating duplicates

## 📦 Install

Download the latest `ClipVault-x.y.z.dmg` from [**Releases**](https://github.com/xiewei3536/ClipVault/releases/latest), open it and drag **ClipVault** into **Applications**.

First launch:

1. The app is not notarized by Apple — right-click **ClipVault.app** → **Open** the first time (Gatekeeper).
2. A 📋 icon appears in the menu bar. Press `⇧⌘V` to open the panel.
3. To paste directly into other apps, allow ClipVault under **System Settings → Privacy & Security → Accessibility** when prompted. Without the permission items are still copied — just press `⌘V` yourself.

> Since 1.0.3 the app is signed with a stable identity, so the Accessibility permission survives updates. If you upgraded from 1.0.2, or the toggle shows enabled but pasting does not work, use **Settings → General → Repair Permission…** once and switch ClipVault on again.

## ⌨️ Keyboard shortcuts

| Shortcut | Action |
|---|---|
| `⇧⌘V` | Open / close the panel (customizable) |
| `↑` `↓` | Navigate |
| `⏎` | Paste |
| `⌥⏎` | Paste as plain text |
| `Space` | Preview (full content + exact timestamps) |
| `⌘1`–`⌘9` | Paste items 1–9 instantly |
| `⌘P` | Pin / unpin |
| `⌘⌫` | Delete selected item |
| `⌘,` | Settings |
| `Esc` | Clear search / close |

## 🛠 Build from source

Requires macOS 13+ and Swift 5.9+ (Xcode or Command Line Tools).

```bash
git clone https://github.com/xiewei3536/ClipVault.git
cd ClipVault
./Scripts/build.sh        # → dist/ClipVault.app (universal arm64 + x86_64)
```

Other commands:

```bash
swift build                                  # debug build (native arch)
swift run ClipVault --snapshot /tmp/shots    # render UI screenshots offscreen (dev tool)
swift Scripts/make_icon.swift "$PWD"         # regenerate the app icon
./Scripts/release.sh 1.2.3                   # build, package DMG, sign appcast, publish a GitHub release
```

Releases are also built automatically by GitHub Actions whenever a `v*` tag is pushed (see `.github/workflows/release.yml`).


Development builds use an ad-hoc signature by default and never access your private signing key. **Do not install them over a stable-signed release** if you want to preserve Accessibility authorization. For releases, prefer `./Scripts/release.sh <version>`: GitHub Actions signs with the configured stable identity without a local Keychain prompt. Local stable signing requires an explicit `CODESIGN_IDENTITY="ClipVault Developer"` and may ask for Keychain authorization; a missing requested identity fails the build instead of silently falling back.

### Checks and safe snapshots

Regression tests require **Swift 6+** (Swift Testing); building the app still supports Swift 5.9+.

```bash
./Scripts/check.sh --snapshots  # tests, shell/plist checks, UI rendering, data-isolation check
swift run ClipVault --snapshot /tmp/clipvault-shots --language en
# --language: en / zh-Hant / zh-Hans
```

Snapshot mode **always** uses disposable sample history and isolated preferences, even when `CLIPVAULT_DATA_DIR` is set. It never clears your actual history. History is saved as `index.json` with a mirror `index.backup.json`; the mirror is refreshed on successful saves and does not intentionally retain deleted history. If both indexes are unreadable, the originals are preserved and a warning is shown instead of silently replacing them.

## 🗂 Data & privacy

History is stored locally at `~/Library/Application Support/ClipVault/` (a JSON index plus blob files for images/RTF). Nothing ever leaves your Mac — the only network access is the Sparkle update check against GitHub Releases.

## 📄 License

[MIT](LICENSE)
