import SwiftUI
import AppKit

// MARK: - Window controller

final class SettingsWindowController: NSObject, NSWindowDelegate {
    static let shared = SettingsWindowController()
    private(set) var window: NSWindow?

    func show() {
        if window == nil {
            let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 720, height: 500),
                             styleMask: [.titled, .closable, .fullSizeContentView],
                             backing: .buffered, defer: false)
            w.titlebarAppearsTransparent = true
            w.titleVisibility = .hidden
            w.isMovableByWindowBackground = true
            w.isReleasedWhenClosed = false
            w.center()
            let root = SettingsRootView()
                .environmentObject(Prefs.shared)
                .environmentObject(L10n.shared)
                .environmentObject(HistoryStore.shared)
            w.contentView = NSHostingView(rootView: root)
            w.delegate = self
            window = w
        }
        window?.title = tr("settings.title")
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }
}

// MARK: - Root

enum SettingsSection: String, CaseIterable, Identifiable {
    case general, hotkey, data, about
    var id: String { rawValue }

    var symbol: String {
        switch self {
        case .general: return "gearshape.fill"
        case .hotkey:  return "command.square.fill"
        case .data:    return "internaldrive.fill"
        case .about:   return "sparkles"
        }
    }

    var label: String { tr("settings.\(rawValue)") }
}

struct SettingsRootView: View {
    @State private var section: SettingsSection = .general
    @EnvironmentObject var l10n: L10n

    var body: some View {
        HStack(spacing: 0) {
            sidebar
            Divider()
            ScrollView {
                Group {
                    switch section {
                    case .general: GeneralSettingsView()
                    case .hotkey:  HotkeySettingsView()
                    case .data:    DataSettingsView()
                    case .about:   AboutView()
                    }
                }
                .padding(24)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .background(Color(nsColor: .windowBackgroundColor))
        }
        .frame(width: 720, height: 500)
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 8) {
                if let icon = NSApp.applicationIconImage {
                    Image(nsImage: icon)
                        .resizable()
                        .frame(width: 30, height: 30)
                }
                VStack(alignment: .leading, spacing: 0) {
                    Text(tr("app.name"))
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                    Text("v" + appVersion)
                        .font(.system(size: 9.5))
                        .foregroundStyle(.tertiary)
                }
            }
            .padding(.horizontal, 10)
            .padding(.top, 36)
            .padding(.bottom, 14)

            ForEach(SettingsSection.allCases) { s in
                Button {
                    section = s
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: s.symbol)
                            .font(.system(size: 12.5))
                            .frame(width: 18)
                            .foregroundStyle(section == s ? AnyShapeStyle(Theme.accentGradient) : AnyShapeStyle(Color.secondary))
                        Text(s.label)
                            .font(.system(size: 12.5, weight: section == s ? .semibold : .regular))
                        Spacer()
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(section == s ? Color.primary.opacity(0.08) : .clear)
                    )
                    .contentShape(RoundedRectangle(cornerRadius: 8))
                }
                .buttonStyle(.plain)
            }
            Spacer()
        }
        .padding(.horizontal, 10)
        .frame(width: 190)
        .background(VisualEffectBackground(material: .sidebar))
    }
}

var appVersion: String {
    Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
}

// MARK: - Reusable pieces

struct SettingsCard<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            content
        }
        .padding(.horizontal, 14)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Color.primary.opacity(0.04))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(Color.primary.opacity(0.07), lineWidth: 1)
                )
        )
    }
}

struct SettingRow<Control: View>: View {
    let title: String
    var note: String? = nil
    @ViewBuilder var control: Control

    var body: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(size: 12.5))
                if let note {
                    Text(note)
                        .font(.system(size: 10.5))
                        .foregroundStyle(.tertiary)
                }
            }
            Spacer()
            control
        }
        .padding(.vertical, 10)
    }
}

struct SectionHeader: View {
    let text: String
    var body: some View {
        Text(text)
            .font(.system(size: 11, weight: .bold, design: .rounded))
            .foregroundStyle(.secondary)
            .textCase(.uppercase)
            .padding(.bottom, 6)
            .padding(.top, 14)
    }
}

// MARK: - General

struct GeneralSettingsView: View {
    @EnvironmentObject var prefs: Prefs
    @EnvironmentObject var l10n: L10n
    @State private var axTrusted = PasteService.shared.isAccessibilityTrusted

    private let limits = [100, 200, 500, 1000, 2000]

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            SectionHeader(text: tr("settings.language"))
            SettingsCard {
                SettingRow(title: tr("settings.language")) {
                    Picker("", selection: $l10n.language) {
                        ForEach(AppLanguage.allCases) { lang in
                            Text(lang.displayName).tag(lang)
                        }
                    }
                    .labelsHidden()
                    .frame(width: 160)
                }
                Divider()
                SettingRow(title: tr("settings.appearance")) {
                    Picker("", selection: $prefs.appearance) {
                        ForEach(AppAppearance.allCases) { a in
                            Text(a.label).tag(a)
                        }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    .frame(width: 220)
                }
            }

            SectionHeader(text: tr("settings.general"))
            SettingsCard {
                SettingRow(title: tr("settings.launchAtLogin")) {
                    Toggle("", isOn: $prefs.launchAtLogin).toggleStyle(.switch).labelsHidden()
                        .accessibilityLabel(tr("settings.launchAtLogin"))
                }
                Divider()
                SettingRow(title: tr("settings.historyLimit"), note: tr("settings.historyLimit.note")) {
                    Picker("", selection: $prefs.historyLimit) {
                        ForEach(limits, id: \.self) { n in
                            Text("\(n)").tag(n)
                        }
                    }
                    .labelsHidden()
                    .frame(width: 100)
                    .accessibilityLabel(tr("settings.historyLimit"))
                }
                Divider()
                SettingRow(title: tr("settings.sound")) {
                    Toggle("", isOn: $prefs.playSound).toggleStyle(.switch).labelsHidden()
                        .accessibilityLabel(tr("settings.sound"))
                }
            }

            SectionHeader(text: tr("action.paste"))
            SettingsCard {
                SettingRow(title: tr("settings.autoPaste"),
                           note: (prefs.autoPaste && !axTrusted)
                               ? tr("settings.autoPaste.note") + " " + tr("settings.autoPaste.staleNote")
                               : tr("settings.autoPaste.note")) {
                    HStack(spacing: 10) {
                        if prefs.autoPaste {
                            if axTrusted {
                                HStack(spacing: 4) {
                                    Circle().fill(.green).frame(width: 7, height: 7)
                                    Text(tr("settings.autoPaste.granted"))
                                        .font(.system(size: 10.5))
                                        .foregroundStyle(.secondary)
                                }
                            } else {
                                Button(tr("settings.autoPaste.repair")) {
                                    PasteService.shared.repairAccessibility()
                                }
                                .font(.system(size: 11))
                            }
                        }
                        Toggle("", isOn: $prefs.autoPaste).toggleStyle(.switch).labelsHidden()
                        .accessibilityLabel(tr("settings.autoPaste"))
                    }
                }
                Divider()
                SettingRow(title: tr("settings.plainDefault")) {
                    Toggle("", isOn: $prefs.plainTextByDefault).toggleStyle(.switch).labelsHidden()
                        .accessibilityLabel(tr("settings.plainDefault"))
                }
            }

            SectionHeader(text: tr("settings.concealed"))
            SettingsCard {
                SettingRow(title: tr("capture.pause"), note: tr("capture.note")) {
                    Toggle("", isOn: $prefs.capturePaused).toggleStyle(.switch).labelsHidden()
                        .accessibilityLabel(tr("capture.pause"))
                }
                Divider()
                SettingRow(title: tr("settings.concealed"), note: tr("settings.concealed.note")) {
                    Toggle("", isOn: $prefs.ignoreConcealed).toggleStyle(.switch).labelsHidden()
                        .accessibilityLabel(tr("settings.concealed"))
                }
            }
        }
        .onReceive(Timer.publish(every: 2, on: .main, in: .common).autoconnect()) { _ in
            axTrusted = PasteService.shared.isAccessibilityTrusted
        }
    }
}

// MARK: - Hotkey

struct HotkeySettingsView: View {
    @EnvironmentObject var prefs: Prefs
    @EnvironmentObject var l10n: L10n
    @ObservedObject private var hotkeys = HotkeyManager.shared
    @State private var isRecording = false
    @State private var monitor: Any?

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            SectionHeader(text: tr("settings.hotkey"))
            SettingsCard {
                SettingRow(title: tr("hotkey.title"), note: tr("hotkey.record")) {
                    Button {
                        isRecording ? stopRecording() : startRecording()
                    } label: {
                        Text(isRecording ? tr("hotkey.recording") : prefs.hotkeyDescription)
                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                            .foregroundStyle(isRecording ? AnyShapeStyle(Theme.accentGradient) : AnyShapeStyle(Color.primary))
                            .frame(minWidth: 130)
                            .padding(.vertical, 6)
                            .background(
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .fill(Color.primary.opacity(0.06))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                                            .strokeBorder(isRecording ? Theme.accent : Color.primary.opacity(0.12),
                                                          lineWidth: isRecording ? 1.5 : 1)
                                    )
                            )
                    }
                    .buttonStyle(.plain)
                }
                Divider()
                SettingRow(title: tr("hotkey.reset")) {
                    Button(tr("hotkey.reset")) {
                        stopRecording()
                        prefs.hotkeyKeyCode = 9 // kVK_ANSI_V
                        prefs.hotkeyModifiers = KeyCodeHelper.carbonModifiers(from: [.command, .shift])
                        HotkeyManager.shared.registerFromPrefs()
                    }
                    .font(.system(size: 11.5))
                }
            }

            if hotkeys.registrationFailed {
                Label(tr("hotkey.conflict"), systemImage: "exclamationmark.triangle.fill")
                    .font(.system(size: 11.5))
                    .foregroundStyle(.orange)
                    .padding(.top, 12)
            }

            HStack(spacing: 8) {
                Image(systemName: "lightbulb.fill")
                    .foregroundStyle(.yellow)
                    .font(.system(size: 12))
                Text(tr("hotkey.tip"))
                    .font(.system(size: 11.5))
                    .foregroundStyle(.secondary)
            }
            .padding(.top, 16)
        }
        .onDisappear { stopRecording() }
    }

    private func startRecording() {
        isRecording = true
        HotkeyManager.shared.unregister()
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            defer { stopRecording() }
            if event.keyCode == 53 { return nil } // Esc cancels
            let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
            let carbon = KeyCodeHelper.carbonModifiers(from: flags)
            let meaningful = flags.intersection([.command, .control, .option])
            guard !meaningful.isEmpty || KeyCodeHelper.isFunctionKey(UInt32(event.keyCode)) else { return nil }
            prefs.hotkeyKeyCode = UInt32(event.keyCode)
            prefs.hotkeyModifiers = carbon
            return nil
        }
    }

    private func stopRecording() {
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
        isRecording = false
        HotkeyManager.shared.registerFromPrefs()
    }
}

// MARK: - Data

struct DataSettingsView: View {
    @EnvironmentObject var store: HistoryStore
    @EnvironmentObject var l10n: L10n
    @State private var usage: Int64 = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            SectionHeader(text: tr("settings.data"))
            if let warning = store.storageWarning {
                Label(tr(warning), systemImage: "exclamationmark.triangle.fill")
                    .font(.system(size: 11.5))
                    .foregroundStyle(.orange)
                    .padding(.bottom, 10)
            }
            SettingsCard {
                SettingRow(title: tr("data.usage")) {
                    Text(ByteCountFormatter.string(fromByteCount: usage, countStyle: .file))
                        .font(.system(size: 12.5, weight: .semibold, design: .rounded))
                        .foregroundStyle(.secondary)
                }
                Divider()
                SettingRow(title: tr("footer.items", store.items.count)) {
                    Button(tr("data.openFolder")) {
                        NSWorkspace.shared.open(store.baseDir)
                    }
                    .font(.system(size: 11.5))
                }
                Divider()
                SettingRow(title: tr("data.clear")) {
                    Button(role: .destructive) {
                        confirmClear()
                    } label: {
                        Text(tr("data.clear"))
                            .foregroundStyle(.red)
                            .font(.system(size: 11.5))
                    }
                }
            }
        }
        .onAppear { refresh() }
        .onReceive(store.$items.debounce(for: .seconds(1.2), scheduler: RunLoop.main)) { _ in refresh() }
    }

    private func refresh() {
        DispatchQueue.global(qos: .utility).async {
            let u = store.storageUsage()
            DispatchQueue.main.async { usage = u }
        }
    }

    private func confirmClear() {
        HistoryActions.confirmClear(allowPinned: true)
        refresh()
    }
}

// MARK: - About

struct AboutView: View {
    @EnvironmentObject var l10n: L10n
    @State private var autoDownload = UpdaterManager.shared.automaticallyDownloadsUpdates

    private var archLabel: String {
        #if arch(arm64)
        return "Apple Silicon (arm64)"
        #else
        return "Intel (x86_64)"
        #endif
    }

    var body: some View {
        VStack(spacing: 14) {
            Spacer(minLength: 20)
            if let icon = NSApp.applicationIconImage {
                Image(nsImage: icon)
                    .resizable()
                    .frame(width: 96, height: 96)
                    .shadow(color: Theme.accent.opacity(0.35), radius: 18, y: 6)
            }
            Text(tr("app.name"))
                .font(.system(size: 24, weight: .bold, design: .rounded))
            Text(tr("app.tagline"))
                .font(.system(size: 12.5))
                .foregroundStyle(.secondary)

            Text(tr("about.version", appVersion))
                .font(.system(size: 11.5, weight: .medium))
                .foregroundStyle(.tertiary)

            VStack(spacing: 5) {
                Label(tr("about.universal"), systemImage: "cpu")
                Label(tr("about.running", archLabel), systemImage: "bolt.fill")
                Label(tr("about.features"), systemImage: "wand.and.stars")
            }
            .font(.system(size: 11.5))
            .foregroundStyle(.secondary)
            .padding(.top, 8)

            VStack(spacing: 10) {
                Button {
                    UpdaterManager.shared.checkForUpdates()
                } label: {
                    Label(tr("update.check"), systemImage: "arrow.triangle.2.circlepath")
                        .font(.system(size: 12, weight: .semibold))
                }
                .buttonStyle(.borderedProminent)
                .tint(Theme.accent)

                Toggle(tr("update.auto"), isOn: $autoDownload)
                    .toggleStyle(.checkbox)
                    .font(.system(size: 11.5))
                    .onChange(of: autoDownload) { newValue in
                        UpdaterManager.shared.automaticallyDownloadsUpdates = newValue
                    }

                Text(tr("update.note"))
                    .font(.system(size: 10.5))
                    .foregroundStyle(.tertiary)
            }
            .padding(.top, 14)

            Spacer()
        }
        .frame(maxWidth: .infinity)
    }
}
