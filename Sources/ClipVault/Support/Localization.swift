import Foundation
import Combine

// MARK: - App language

enum AppLanguage: String, CaseIterable, Identifiable {
    case system = "system"
    case english = "en"
    case simplified = "zh-Hans"
    case traditional = "zh-Hant"

    var id: String { rawValue }

    /// Name shown in the language picker (always in its own language).
    var displayName: String {
        switch self {
        case .system:      return L10n.shared.t("language.system")
        case .english:     return "English"
        case .simplified:  return "简体中文"
        case .traditional: return "繁體中文"
        }
    }
}

// MARK: - Localization manager (runtime switchable)

final class L10n: ObservableObject {
    static let shared = L10n()

    private static let defaultsKey = "clipvault.language"

    @Published var language: AppLanguage {
        didSet {
            AppEnvironment.defaults.set(language.rawValue, forKey: Self.defaultsKey)
            rebuildFormatters()
        }
    }

    private(set) var relativeFormatter = RelativeDateTimeFormatter()
    private(set) var fullFormatter = DateFormatter()
    private(set) var timeFormatter = DateFormatter()

    private init() {
        let saved = AppEnvironment.defaults.string(forKey: Self.defaultsKey)
        language = AppLanguage(rawValue: saved ?? "") ?? .system
        rebuildFormatters()
    }

    /// The language actually in effect (resolves `.system`).
    var effective: AppLanguage {
        if language != .system { return language }
        for lang in Locale.preferredLanguages {
            let lower = lang.lowercased()
            if lower.hasPrefix("zh") {
                if lower.contains("hant") || lower.contains("tw") || lower.contains("hk") || lower.contains("mo") {
                    return .traditional
                }
                return .simplified
            }
            if lower.hasPrefix("en") { return .english }
        }
        return .english
    }

    var locale: Locale {
        switch effective {
        case .english:     return Locale(identifier: "en_US")
        case .simplified:  return Locale(identifier: "zh_CN")
        case .traditional: return Locale(identifier: "zh_TW")
        case .system:      return Locale.current
        }
    }

    private func rebuildFormatters() {
        let loc = locale
        relativeFormatter = RelativeDateTimeFormatter()
        relativeFormatter.locale = loc
        relativeFormatter.unitsStyle = .short

        fullFormatter = DateFormatter()
        fullFormatter.locale = loc
        fullFormatter.dateStyle = .medium
        fullFormatter.timeStyle = .medium

        timeFormatter = DateFormatter()
        timeFormatter.locale = loc
        timeFormatter.dateFormat = "HH:mm"
    }

    func relative(_ date: Date, from now: Date = Date()) -> String {
        let interval = now.timeIntervalSince(date)
        if interval < 60 { return t("time.justNow") }
        return relativeFormatter.localizedString(for: date, relativeTo: now)
    }

    func full(_ date: Date) -> String { fullFormatter.string(from: date) }

    func t(_ key: String) -> String {
        let lang = effective
        guard let entry = Self.table[key] else { return key }
        switch lang {
        case .simplified:  return entry.hans
        case .traditional: return entry.hant
        default:           return entry.en
        }
    }

    func t(_ key: String, _ args: CVarArg...) -> String {
        String(format: t(key), locale: locale, arguments: args)
    }

    // MARK: - String table

    struct Entry { let en: String; let hans: String; let hant: String }

    private static let table: [String: Entry] = [
        // Capture controls, safe persistence, and refined panel states
        "panel.subtitle": Entry(en: "On-device. Always within reach.", hans: "只在本机，随手即得。", hant: "只在本機，隨手即得。"),
        "capture.active": Entry(en: "Capturing", hans: "正在记录", hant: "正在記錄"),
        "capture.paused": Entry(en: "Capture paused", hans: "已暂停记录", hant: "已暫停記錄"),
        "capture.pause": Entry(en: "Pause capture", hans: "暂停记录", hant: "暫停記錄"),
        "capture.resume": Entry(en: "Resume capture", hans: "继续记录", hant: "繼續記錄"),
        "capture.note": Entry(en: "New copies are not saved while paused. Your existing history stays available.", hans: "暂停期间不会保存新复制的内容，已有历史仍可使用。", hant: "暫停期間不會儲存新複製的內容，既有歷史仍可使用。"),
        "search.clear": Entry(en: "Clear search", hans: "清除搜索", hant: "清除搜尋"),
        "search.reset": Entry(en: "Show all history", hans: "显示全部历史", hant: "顯示全部歷史"),
        "empty.results": Entry(en: "No matching clips", hans: "没有找到匹配内容", hant: "找不到符合的內容"),
        "empty.filter": Entry(en: "Nothing here yet", hans: "此分类还没有内容", hant: "此分類還沒有內容"),
        "empty.filter.note": Entry(en: "Try another category, or copy something new to get started.", hans: "试试其他分类，或复制新内容开始记录。", hant: "試試其他分類，或複製新內容開始記錄。"),
        "hotkey.conflict": Entry(en: "This shortcut is unavailable. Choose another combination.", hans: "此快捷键无法注册，请选择其他组合。", hant: "此快捷鍵無法註冊，請選擇其他組合。"),
        "menu.more": Entry(en: "More actions", hans: "更多操作", hant: "更多操作"),
        "toast.unavailable": Entry(en: "Content is unavailable. Your clipboard was not replaced.", hans: "内容已无法读取，未替换当前剪贴板。", hant: "內容已無法讀取，未替換目前剪貼簿。"),
        "storage.failed": Entry(en: "History could not be saved. Check free disk space and folder permissions.", hans: "无法保存历史，请检查磁盘空间与文件夹权限。", hant: "無法儲存歷史，請檢查磁碟空間與資料夾權限。"),
        "storage.recovered": Entry(en: "History was recovered from its local backup.", hans: "已从本机备份恢复历史记录。", hant: "已從本機備份復原歷史記錄。"),
        "storage.unreadable": Entry(en: "History files could not be read and were left untouched. New clips stay in memory only; open the data folder in Settings before quitting.", hans: "历史文件无法读取，已保留原文件。新内容仅暂存在内存；退出前请在设置中打开数据文件夹检查。", hant: "歷史檔案無法讀取，已保留原檔。新內容僅暫存在記憶體；結束前請在設定中開啟資料夾檢查。"),

        // General
        "app.name":            Entry(en: "ClipVault", hans: "剪贴宝", hant: "剪貼寶"),
        "app.tagline":         Entry(en: "Your clipboard, remembered beautifully.",
                                      hans: "优雅记住你复制过的一切。",
                                      hant: "優雅記住你複製過的一切。"),

        // Menu
        "menu.show":           Entry(en: "Show ClipVault", hans: "显示剪贴宝", hant: "顯示剪貼寶"),
        "menu.settings":       Entry(en: "Settings…", hans: "设置…", hant: "設定…"),
        "menu.clear":          Entry(en: "Clear Unpinned History", hans: "清除未固定历史", hant: "清除未釘選歷史"),
        "menu.quit":           Entry(en: "Quit ClipVault", hans: "退出剪贴宝", hant: "結束剪貼寶"),

        // Search & filters
        "search.placeholder":  Entry(en: "Search history…", hans: "搜索剪贴历史…", hant: "搜尋剪貼歷史…"),
        "filter.all":          Entry(en: "All", hans: "全部", hant: "全部"),
        "filter.text":         Entry(en: "Text", hans: "文本", hant: "文字"),
        "filter.image":        Entry(en: "Images", hans: "图片", hant: "圖片"),
        "filter.link":         Entry(en: "Links", hans: "链接", hant: "連結"),
        "filter.file":         Entry(en: "Files", hans: "文件", hant: "檔案"),
        "filter.color":        Entry(en: "Colors", hans: "颜色", hant: "顏色"),
        "filter.pinned":       Entry(en: "Pinned", hans: "已固定", hant: "已釘選"),

        // Sections
        "section.pinned":      Entry(en: "Pinned", hans: "已固定", hant: "已釘選"),
        "section.today":       Entry(en: "Today", hans: "今天", hant: "今天"),
        "section.yesterday":   Entry(en: "Yesterday", hans: "昨天", hant: "昨天"),
        "section.thisWeek":    Entry(en: "This Week", hans: "本周", hant: "本週"),
        "section.earlier":     Entry(en: "Earlier", hans: "更早", hant: "更早"),

        // Kinds
        "kind.text":           Entry(en: "Text", hans: "文本", hant: "文字"),
        "kind.richText":       Entry(en: "Rich Text", hans: "富文本", hant: "富文字"),
        "kind.image":          Entry(en: "Image", hans: "图片", hant: "圖片"),
        "kind.link":           Entry(en: "Link", hans: "链接", hant: "連結"),
        "kind.file":           Entry(en: "File", hans: "文件", hant: "檔案"),
        "kind.color":          Entry(en: "Color", hans: "颜色", hant: "顏色"),

        // Row meta
        "meta.characters":     Entry(en: "%d characters", hans: "%d 个字符", hant: "%d 個字元"),
        "meta.files":          Entry(en: "%d files", hans: "%d 个文件", hant: "%d 個檔案"),
        "meta.usedTimes":      Entry(en: "Used %d times", hans: "使用 %d 次", hant: "使用 %d 次"),
        "time.justNow":        Entry(en: "just now", hans: "刚刚", hant: "剛剛"),

        // Actions
        "action.paste":        Entry(en: "Paste", hans: "粘贴", hant: "貼上"),
        "action.copy":         Entry(en: "Copy", hans: "复制", hant: "複製"),
        "action.pin":          Entry(en: "Pin", hans: "固定", hant: "釘選"),
        "action.unpin":        Entry(en: "Unpin", hans: "取消固定", hant: "取消釘選"),
        "action.delete":       Entry(en: "Delete", hans: "删除", hant: "刪除"),
        "action.preview":      Entry(en: "Preview", hans: "预览", hant: "預覽"),
        "action.pastePlain":   Entry(en: "Paste as Plain Text", hans: "以纯文本粘贴", hant: "以純文字貼上"),

        // Footer hints
        "hint.navigate":       Entry(en: "Navigate", hans: "移动", hant: "移動"),
        "hint.paste":          Entry(en: "Paste", hans: "粘贴", hant: "貼上"),
        "hint.plain":          Entry(en: "Plain", hans: "纯文本", hant: "純文字"),
        "hint.preview":        Entry(en: "Preview", hans: "预览", hant: "預覽"),
        "hint.close":          Entry(en: "Close", hans: "关闭", hant: "關閉"),
        "footer.items":        Entry(en: "%d items", hans: "%d 条记录", hant: "%d 筆記錄"),

        // Empty state
        "empty.title":         Entry(en: "Nothing here yet", hans: "这里还空空如也", hant: "這裡還空空如也"),
        "empty.subtitle":      Entry(en: "Copy something and it will appear here instantly.",
                                      hans: "复制任何内容，都会立刻出现在这里。",
                                      hant: "複製任何內容，都會立刻出現在這裡。"),
        "empty.search":        Entry(en: "No results for “%@”", hans: "没有找到“%@”", hant: "沒有找到「%@」"),

        // Preview overlay
        "preview.createdAt":   Entry(en: "Copied at", hans: "复制于", hant: "複製於"),
        "preview.lastUsed":    Entry(en: "Last used", hans: "最近使用", hant: "最近使用"),
        "preview.source":      Entry(en: "Source", hans: "来源", hant: "來源"),
        "preview.size":        Entry(en: "Size", hans: "大小", hant: "大小"),
        "preview.dimensions":  Entry(en: "Dimensions", hans: "尺寸", hant: "尺寸"),

        // Settings
        "settings.title":      Entry(en: "Settings", hans: "设置", hant: "設定"),
        "settings.general":    Entry(en: "General", hans: "通用", hant: "一般"),
        "settings.hotkey":     Entry(en: "Hotkey", hans: "快捷键", hant: "快捷鍵"),
        "settings.data":       Entry(en: "Data", hans: "数据", hant: "資料"),
        "settings.about":      Entry(en: "About", hans: "关于", hant: "關於"),

        "settings.language":   Entry(en: "Language", hans: "语言", hant: "語言"),
        "language.system":     Entry(en: "Follow System", hans: "跟随系统", hant: "跟隨系統"),

        "settings.appearance":         Entry(en: "Appearance", hans: "外观", hant: "外觀"),
        "appearance.system":           Entry(en: "Auto", hans: "自动", hant: "自動"),
        "appearance.light":            Entry(en: "Light", hans: "浅色", hant: "淺色"),
        "appearance.dark":             Entry(en: "Dark", hans: "深色", hant: "深色"),

        "settings.launchAtLogin":      Entry(en: "Launch at login", hans: "登录时启动", hant: "登入時啟動"),
        "settings.historyLimit":       Entry(en: "History limit", hans: "历史上限", hant: "歷史上限"),
        "settings.historyLimit.note":  Entry(en: "Pinned items are always kept.", hans: "固定的条目永远保留。", hant: "釘選的項目永遠保留。"),
        "settings.autoPaste":          Entry(en: "Paste directly into the active app", hans: "直接粘贴到当前应用", hant: "直接貼上到目前的應用程式"),
        "settings.autoPaste.note":     Entry(en: "Requires Accessibility permission.", hans: "需要辅助功能权限。", hant: "需要輔助使用權限。"),
        "settings.autoPaste.granted":  Entry(en: "Permission granted", hans: "已授权", hant: "已授權"),
        "settings.autoPaste.request":  Entry(en: "Grant Permission…", hans: "前往授权…", hant: "前往授權…"),
        "settings.plainDefault":       Entry(en: "Always paste as plain text", hans: "总是以纯文本粘贴", hant: "總是以純文字貼上"),
        "settings.sound":              Entry(en: "Play sound on copy", hans: "复制时播放音效", hant: "複製時播放音效"),
        "settings.concealed":          Entry(en: "Ignore passwords & sensitive content", hans: "忽略密码等敏感内容", hant: "忽略密碼等敏感內容"),
        "settings.concealed.note":     Entry(en: "Skips items marked as concealed by password managers.",
                                             hans: "跳过密码管理器标记为隐藏的内容。",
                                             hant: "跳過密碼管理器標記為隱藏的內容。"),

        "hotkey.title":        Entry(en: "Open ClipVault panel", hans: "打开剪贴宝面板", hant: "開啟剪貼寶面板"),
        "hotkey.record":       Entry(en: "Click, then press new shortcut", hans: "点击后按下新快捷键", hant: "點擊後按下新快捷鍵"),
        "hotkey.recording":    Entry(en: "Press shortcut…", hans: "请按下快捷键…", hant: "請按下快捷鍵…"),
        "hotkey.reset":        Entry(en: "Reset to ⇧⌘V", hans: "恢复默认 ⇧⌘V", hant: "恢復預設 ⇧⌘V"),
        "hotkey.tip":          Entry(en: "Tip: ⌘1–⌘9 pastes the first nine items instantly.",
                                     hans: "小技巧：⌘1–⌘9 可瞬间粘贴前九条记录。",
                                     hant: "小技巧：⌘1–⌘9 可瞬間貼上前九筆記錄。"),

        "data.usage":          Entry(en: "Storage used", hans: "已用存储", hant: "已用儲存空間"),
        "data.openFolder":     Entry(en: "Open Data Folder", hans: "打开数据文件夹", hant: "開啟資料夾"),
        "data.clear":          Entry(en: "Clear History…", hans: "清除历史…", hant: "清除歷史…"),
        "data.clear.title":    Entry(en: "Clear clipboard history?", hans: "清除剪贴历史？", hant: "清除剪貼歷史？"),
        "data.clear.message":  Entry(en: "This cannot be undone.", hans: "此操作无法撤销。", hant: "此操作無法復原。"),
        "data.clear.unpinned": Entry(en: "Clear Unpinned", hans: "清除未固定", hant: "清除未釘選"),
        "data.clear.all":      Entry(en: "Clear Everything", hans: "全部清除", hant: "全部清除"),
        "data.cancel":         Entry(en: "Cancel", hans: "取消", hant: "取消"),

        "about.version":       Entry(en: "Version %@", hans: "版本 %@", hant: "版本 %@"),
        "about.universal":     Entry(en: "Universal — Apple Silicon & Intel", hans: "通用二进制 — Apple 芯片与 Intel", hant: "通用二進位 — Apple 晶片與 Intel"),
        "about.running":       Entry(en: "Running natively on %@", hans: "正以 %@ 原生运行", hant: "正以 %@ 原生執行"),
        "about.features":      Entry(en: "Unlimited history · Smart categories · Pinboard · Instant paste",
                                     hans: "海量历史 · 智能分类 · 固定收藏 · 瞬间粘贴",
                                     hant: "海量歷史 · 智慧分類 · 釘選收藏 · 瞬間貼上"),

        // Accessibility alert
        "ax.title":            Entry(en: "Enable direct paste", hans: "开启直接粘贴", hant: "開啟直接貼上"),
        "ax.message":          Entry(en: "Direct paste needs the Accessibility permission. Click “Open System Settings”, then turn on ClipVault in the list.\n\nIf ClipVault already appears enabled there but pasting still fails, that grant belongs to a previous build of the app (macOS ties it to the code signature). ClipVault clears the stale record for you — just switch it on once more.\n\nWithout the permission items are still copied; press ⌘V yourself.",
                                     hans: "直接粘贴需要「辅助功能」权限。点击「打开系统设置」，然后在列表中开启剪贴宝。\n\n如果列表中剪贴宝已显示为开启却仍无法粘贴，那是旧版本残留的授权记录（macOS 会把授权绑定到 App 签名）。剪贴宝会自动清除旧记录，请再开启一次即可。\n\n未授权时内容仍会复制，自行按 ⌘V 即可。",
                                     hant: "直接貼上需要「輔助使用」權限。按下「打開系統設定」，然後在清單中開啟剪貼寶。\n\n如果清單中剪貼寶已顯示為開啟卻仍無法貼上，那是舊版本殘留的授權記錄（macOS 會把授權綁定到 App 簽章）。剪貼寶會自動清除舊記錄，請再開啟一次即可。\n\n未授權時內容仍會複製，自行按 ⌘V 即可。"),
        "ax.open":             Entry(en: "Open System Settings", hans: "打开系统设置", hant: "打開系統設定"),
        "ax.later":            Entry(en: "Later", hans: "稍后", hant: "稍後"),
        "settings.autoPaste.repair":    Entry(en: "Repair Permission…", hans: "修复授权…", hant: "修復授權…"),
        "settings.autoPaste.staleNote": Entry(en: "Shown as enabled in System Settings but not working? Click Repair — that grant belongs to an older build.",
                                             hans: "系统设置里显示已开启却无效？点击「修复授权」— 该记录属于旧版本。",
                                             hant: "系統設定裡顯示已開啟卻無效？點擊「修復授權」— 該記錄屬於舊版本。"),

        // Updates
        "update.check":        Entry(en: "Check for Updates…", hans: "检查更新…", hant: "檢查更新…"),
        "update.auto":         Entry(en: "Download & install updates automatically",
                                     hans: "自动下载并安装更新", hant: "自動下載並安裝更新"),
        "update.note":         Entry(en: "ClipVault checks GitHub for new versions once a day.",
                                     hans: "剪贴宝每天自动向 GitHub 检查一次新版本。",
                                     hant: "剪貼寶每天自動向 GitHub 檢查一次新版本。"),

        // Toast
        "toast.copied":        Entry(en: "Copied", hans: "已复制", hant: "已複製"),
        "toast.pasted":        Entry(en: "Pasted", hans: "已粘贴", hant: "已貼上"),
        "toast.deleted":       Entry(en: "Deleted", hans: "已删除", hant: "已刪除"),
    ]
}

/// Global shorthand.
func tr(_ key: String) -> String { L10n.shared.t(key) }
func tr(_ key: String, _ args: CVarArg...) -> String {
    String(format: L10n.shared.t(key), locale: L10n.shared.locale, arguments: args)
}
