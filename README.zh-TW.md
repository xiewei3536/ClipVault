<div align="center">

<img src="Resources/AppIcon.iconset/icon_256x256.png" width="120" alt="ClipVault 圖示">

# ClipVault 剪貼寶

**優雅記住你複製過的一切。**

精緻、原生的 macOS 剪貼簿歷史管理工具。
Universal Binary — 原生支援 **Apple Silicon（M 系列）** 與 **Intel** 晶片，需 macOS 13+。

[English](README.md) · **繁體中文** · [简体中文](README.zh-CN.md)

![Platform](https://img.shields.io/badge/platform-macOS%2013%2B-blue)
![Arch](https://img.shields.io/badge/arch-arm64%20%7C%20x86__64-purple)
![Swift](https://img.shields.io/badge/Swift-5.9-orange)
![License](https://img.shields.io/badge/license-MIT-green)

<img src="docs/screenshots/panel-dark-zh-Hant.png" width="760" alt="ClipVault 主面板">

</div>

## 1.1 更新重點

- **更精緻的工作空間** — 重製深淺色面板、分類數量、即時擷取狀態、清楚的空白狀態與無障礙控制。
- **需要隱私時暫停記錄** — 面板、選單列與設定皆可暫停／繼續；暫停期間複製的內容不會在恢復後補記。
- **更好找的搜尋** — 多關鍵字可跨內容、來源 App 與完整檔案路徑比對，忽略大小寫、重音及全半形，並快取結果。
- **更可靠的資料保護** — 原子寫入、結束前儲存、本機備份復原、限本人存取的檔案權限、清除前確認，並防止延遲貼到錯誤 App。

完整更新記錄見 [CHANGELOG.md](CHANGELOG.md)。

## ✨ 功能特色

- 📋 **完整剪貼簿歷史** — 純文字、富文字（RTF）、圖片、檔案、連結、HEX 色碼，全部自動記錄
- 🕐 **清楚的時間記錄** — 每筆保存「複製時間 + 最近使用時間 + 使用次數」；列表依 今天／昨天／本週／更早 分組，滑鼠停留與預覽可看完整時間戳
- ⌨️ **全域快捷鍵** — 任何地方按 `⇧⌘V` 呼出面板（可完全自訂）
- ⚡ **瞬間貼上** — 點擊或按 `⏎` 直接貼回原本使用的 App；`⌘1`–`⌘9` 秒貼前九筆；`⌥⏎` 以純文字貼上
- 🔍 **即時搜尋 + 智慧分類** — 輸入即篩選；自動辨識連結與 HEX 色碼（附即時色票）
- 📌 **釘選收藏** — 常用內容釘選置頂，永不被清除
- 👁 **空白鍵預覽** — 按 `Space` 開啟 Quick Look 式預覽與完整中繼資料
- 🌐 **語言自訂** — 繁體中文、簡體中文、English，即時切換或跟隨系統
- 🔄 **自動更新** — 內建 Sparkle：App 會自動檢查新版本、跳出更新通知，並可自動下載安裝
- 🎨 **精緻介面** — 毛玻璃面板、漸層主題、深淺色模式、來源 App 圖示、可拖曳內容到其他 App
- 🔒 **隱私優先** — 自動略過密碼管理器標記的敏感內容；資料 100% 儲存在本機
- ♻️ **智慧去重** — 重複複製相同內容自動合併升頂並累計次數，不產生重複記錄

## 📦 安裝

到 [**Releases**](https://github.com/xiewei3536/ClipVault/releases/latest) 下載最新的 `ClipVault-x.y.z.dmg`，打開後把 **ClipVault** 拖進 **應用程式** 資料夾。

第一次啟動：

1. App 未經 Apple 公證 — 第一次請對 **ClipVault.app** 按右鍵 → **打開**（通過 Gatekeeper）
2. 選單列會出現 📋 圖示，按 `⇧⌘V` 開啟面板
3. 要「直接貼上」到其他 App，請依提示到 **系統設定 → 隱私權與安全性 → 輔助使用** 允許 ClipVault。未授權時內容仍會複製好，自行按 `⌘V` 即可

> 自 1.0.3 起 App 以固定簽章身分簽名，輔助使用授權會跨更新保留。若你是從 1.0.2 升級，或開關顯示已開啟卻無法貼上，請在 **設定 → 一般 → 修復授權…** 按一次並重新開啟 ClipVault 即可。

## ⌨️ 快捷鍵

| 快捷鍵 | 動作 |
|---|---|
| `⇧⌘V` | 開關面板（可自訂） |
| `↑` `↓` | 移動選擇 |
| `⏎` | 貼上 |
| `⌥⏎` | 以純文字貼上 |
| `Space` | 預覽（完整內容 + 精確時間戳） |
| `⌘1`–`⌘9` | 快速貼上第 1–9 筆 |
| `⌘P` | 釘選／取消釘選 |
| `⌘⌫` | 刪除選中項 |
| `⌘,` | 設定 |
| `Esc` | 清除搜尋／關閉 |

## 🛠 從原始碼建置

需求：macOS 13+、Swift 5.9+（Xcode 或 Command Line Tools 皆可）。

```bash
git clone https://github.com/xiewei3536/ClipVault.git
cd ClipVault
./Scripts/build.sh        # → dist/ClipVault.app（arm64 + x86_64 通用二進位）
```

其他指令：

```bash
swift build                                  # 除錯建置（原生架構）
swift run ClipVault --snapshot /tmp/shots    # 離屏渲染 UI 截圖（開發工具）
swift Scripts/make_icon.swift "$PWD"         # 重新產生 App 圖示
./Scripts/release.sh 1.2.3                   # 建置、打包 DMG、簽署 appcast、發布 GitHub Release
```

推送 `v*` 標籤時，GitHub Actions 也會自動建置並發布（見 `.github/workflows/release.yml`）。


開發建置預設使用臨時簽章，不會存取私人簽章金鑰。若要保留輔助使用授權，**請勿用開發建置覆蓋固定簽章的正式版**。發布建議使用 `./Scripts/release.sh <版本>`，交由 GitHub Actions 使用已設定的固定身分簽章，避免本機鑰匙圈提示。本機固定簽章必須明確設定 `CODESIGN_IDENTITY="ClipVault Developer"`，可能需要鑰匙圈授權；指定身分不存在時會直接失敗，不會偷偷改用臨時簽章。

### 檢查與安全截圖

回歸測試需 **Swift 6+**（Swift Testing）；App 本身仍支援 Swift 5.9+ 建置。

```bash
./Scripts/check.sh --snapshots  # 測試、腳本／plist 檢查、UI 截圖與資料隔離驗證
swift run ClipVault --snapshot /tmp/clipvault-shots --language zh-Hant
# --language：en / zh-Hant / zh-Hans
```

截圖模式**一律使用可拋棄的範例歷史與獨立偏好設定**，即使設定 `CLIPVAULT_DATA_DIR` 也不會清除你的真實歷史。歷史索引為 `index.json`，另有同步鏡像 `index.backup.json`；成功儲存後同步更新鏡像，不刻意保留已刪除的歷史。若兩份索引都無法讀取，會保留原檔並顯示警告，而非悄悄覆寫。

## 🗂 資料與隱私

歷史記錄儲存於本機 `~/Library/Application Support/ClipVault/`（JSON 索引 + 圖片/RTF Blob 檔案）。所有資料不出你的 Mac — 唯一的網路存取是 Sparkle 向 GitHub Releases 檢查更新。

## 📄 授權

[MIT](LICENSE)
