# ClipVault 剪貼寶

優雅記住你複製過的一切 — macOS 剪貼簿歷史管理工具。
**Universal Binary：原生支援 Apple Silicon（M 系列）與 Intel 晶片，macOS 13+。**

![ClipVault](Resources/AppIcon.iconset/icon_256x256.png)

## ✨ 功能特色

| 功能 | 說明 |
|---|---|
| 📋 完整剪貼簿歷史 | 純文字、富文字（RTF）、圖片、檔案、連結、色碼，全部自動記錄 |
| 🕐 清楚的時間記錄 | 每筆記錄保存「複製時間 + 最近使用時間 + 使用次數」；列表依 今天/昨天/本週/更早 分組，顯示相對時間，滑鼠停留與預覽顯示完整時間戳 |
| ⌨️ 全域快捷鍵 | 預設 `⇧⌘V` 呼出面板，可在設定中自訂任意組合鍵 |
| ⚡ 瞬間貼上 | 點擊或按 `⏎` 直接貼回原本的 App（`⌘1`–`⌘9` 秒貼前九筆）；`⌥⏎` 以純文字貼上 |
| 🔍 即時搜尋 + 智慧分類 | 輸入即搜；自動辨識 連結 / HEX 色碼（附色票預覽）/ 檔案 |
| 📌 釘選收藏 | 常用內容釘選置頂，永不被清除 |
| 👁 空白鍵預覽 | 像 Quick Look 一樣按 `Space` 看大圖 / 全文與完整中繼資料 |
| 🌐 語言自訂 | 繁體中文、簡體中文、English，或跟隨系統，即時切換 |
| 🎨 精緻介面 | 毛玻璃面板、漸層主題、深淺色模式、來源 App 圖示、拖曳即用 |
| 🔒 隱私保護 | 自動略過密碼管理器標記的敏感內容（Concealed）；資料 100% 存在本機 |
| ♻️ 智慧去重 | 重複複製相同內容自動合併升頂並累計次數 |

## 🚀 使用

1. 開啟 `ClipVault.app`（選單列會出現 📋 圖示）
2. 按 `⇧⌘V` 呼出面板
3. `↑↓` 選擇 → `⏎` 貼上；`Esc` 關閉
4. 第一次使用「直接貼上」時，依提示到 **系統設定 → 隱私權與安全性 → 輔助使用** 允許 ClipVault（未授權時內容仍會複製，自行按 `⌘V` 即可）

| 快捷鍵 | 動作 |
|---|---|
| `⇧⌘V` | 開關面板（可自訂） |
| `↑` `↓` | 移動選擇 |
| `⏎` | 貼上 |
| `⌥⏎` | 以純文字貼上 |
| `Space` | 預覽（完整內容 + 時間戳） |
| `⌘1`–`⌘9` | 快速貼上第 1–9 筆 |
| `⌘P` | 釘選 / 取消釘選 |
| `⌘⌫` | 刪除選中項 |
| `⌘,` | 設定 |
| `Esc` | 清除搜尋 / 關閉 |

## 🛠 從原始碼建置

需求：macOS 13+、Swift 5.9+（Xcode 或 Command Line Tools 皆可）

```bash
./Scripts/build.sh        # 產出 dist/ClipVault.app（arm64 + x86_64 通用二進位）
```

其他指令：

```bash
swift build                                  # 除錯建置（原生架構）
swift run ClipVault --snapshot /tmp/shots    # 離屏渲染 UI 截圖（開發用）
swift Scripts/make_icon.swift "$PWD"         # 重新產生 App 圖示
```

## 📁 專案結構

```
Sources/ClipVault/
├── main.swift                  # 進入點 / AppDelegate / 選單列
├── Core/
│   ├── ClipItem.swift          # 資料模型（六種類型）
│   ├── HistoryStore.swift      # 持久化（JSON 索引 + Blob 檔案）、去重、釘選
│   ├── ClipboardMonitor.swift  # NSPasteboard 監聽與內容辨識
│   ├── HotkeyManager.swift     # Carbon 全域快捷鍵
│   └── PasteService.swift      # 寫回剪貼簿 + CGEvent 自動貼上
├── UI/
│   ├── PanelController.swift   # 面板視窗 / 鍵盤導覽 / 動作
│   ├── HistoryPanelView.swift  # 主面板（搜尋、分類、清單）
│   ├── ItemRow.swift           # 歷史記錄列
│   ├── PreviewOverlay.swift    # Space 預覽層
│   ├── SettingsWindow.swift    # 設定視窗（一般/快捷鍵/資料/關於）
│   └── Theme.swift             # 主題與視覺元件
└── Support/
    ├── Localization.swift      # 三語系 runtime 切換
    ├── Prefs.swift             # 偏好設定
    └── SnapshotMode.swift      # 離屏 UI 快照（開發工具）
```

資料儲存於 `~/Library/Application Support/ClipVault/`。

## 📄 授權

自由使用、修改、散布。
