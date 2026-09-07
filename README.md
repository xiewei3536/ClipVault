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

1. The app is ad-hoc signed — right-click **ClipVault.app** → **Open** the first time (Gatekeeper).
2. A 📋 icon appears in the menu bar. Press `⇧⌘V` to open the panel.
3. To paste directly into other apps, allow ClipVault under **System Settings → Privacy & Security → Accessibility** when prompted. Without the permission items are still copied — just press `⌘V` yourself.

> After updating to a new version you may need to re-grant the Accessibility permission (remove ClipVault from the list with **−**, then add it again) because the ad-hoc code signature changes between builds. In ClipVault, **Settings → General → Repair Permission…** does this for you in one click.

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

## 🗂 Data & privacy

History is stored locally at `~/Library/Application Support/ClipVault/` (a JSON index plus blob files for images/RTF). Nothing ever leaves your Mac — the only network access is the Sparkle update check against GitHub Releases.

## 📄 License

[MIT](LICENSE)
