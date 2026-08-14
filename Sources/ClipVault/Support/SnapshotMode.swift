import AppKit
import SwiftUI

/// Developer tool: `ClipVault --snapshot /tmp/out` renders the UI to PNGs
/// offscreen (no screen-recording permission needed) and exits.
enum SnapshotMode {
    static func runIfRequested() {
        guard let idx = CommandLine.arguments.firstIndex(of: "--snapshot") else { return }
        let outDir = CommandLine.arguments.count > idx + 1 ? CommandLine.arguments[idx + 1] : "/tmp/clipvault-snapshots"
        try? FileManager.default.createDirectory(atPath: outDir, withIntermediateDirectories: true)

        NSApplication.shared.setActivationPolicy(.accessory)
        NSApplication.shared.finishLaunching()

        seedMockData()
        PanelController.shared.ensureSelection()

        let panelView = HistoryPanelView()
            .environmentObject(PanelController.shared)
            .environmentObject(HistoryStore.shared)
            .environmentObject(Prefs.shared)
            .environmentObject(L10n.shared)

        let settingsView = SettingsRootView()
            .environmentObject(Prefs.shared)
            .environmentObject(L10n.shared)
            .environmentObject(HistoryStore.shared)

        for (name, appearance) in [("dark", NSAppearance(named: .darkAqua)), ("light", NSAppearance(named: .aqua))] {
            NSApp.appearance = appearance
            write(render(panelView, size: PanelController.panelSize), to: "\(outDir)/panel-\(name).png")
        }
        NSApp.appearance = NSAppearance(named: .darkAqua)
        write(render(settingsView, size: NSSize(width: 720, height: 500)), to: "\(outDir)/settings-dark.png")

        print("snapshots written to \(outDir)")
        exit(0)
    }

    private static func render<V: View>(_ view: V, size: NSSize) -> NSBitmapImageRep? {
        let rect = NSRect(origin: .zero, size: size)
        let window = NSWindow(contentRect: rect, styleMask: [.borderless], backing: .buffered, defer: false)
        window.isOpaque = false
        window.backgroundColor = .clear
        let hosting = NSHostingView(rootView: view)
        hosting.frame = rect
        window.contentView = hosting
        hosting.layoutSubtreeIfNeeded()
        // Give SwiftUI a couple of runloop turns to settle async layout.
        for _ in 0..<3 {
            RunLoop.main.run(until: Date().addingTimeInterval(0.05))
        }
        guard let rep = hosting.bitmapImageRepForCachingDisplay(in: hosting.bounds) else { return nil }
        hosting.cacheDisplay(in: hosting.bounds, to: rep)
        return rep
    }

    private static func write(_ rep: NSBitmapImageRep?, to path: String) {
        guard let rep, let png = rep.representation(using: .png, properties: [:]) else { return }
        try? png.write(to: URL(fileURLWithPath: path))
    }

    private static func seedMockData() {
        let store = HistoryStore.shared
        store.clear(includingPinned: true)

        func gradientPNG(w: Int, h: Int, from: NSColor, to: NSColor) -> Data {
            let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: w, pixelsHigh: h,
                                       bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                       colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
            NSGradient(colors: [from, to])!.draw(in: NSRect(x: 0, y: 0, width: w, height: h), angle: -35)
            NSGraphicsContext.restoreGraphicsState()
            return rep.representation(using: .png, properties: [:])!
        }

        var items: [ClipItem] = []

        var pinned = ClipItem(kind: .text, text: "「設計不是外觀與感覺，設計是運作的方式。」 — Steve Jobs",
                              sourceAppName: "Notes", sourceAppBundleID: "com.apple.Notes",
                              byteCount: 80, hash: "mock-pinned")
        pinned.isPinned = true
        items.append(pinned)

        let imgData = gradientPNG(w: 420, h: 200,
                                  from: NSColor(srgbRed: 0.42, green: 0.36, blue: 0.95, alpha: 1),
                                  to: NSColor(srgbRed: 0.93, green: 0.35, blue: 0.55, alpha: 1))
        let imgFile = store.writeBlob(imgData, ext: "png")
        items.append(ClipItem(kind: .image, imageFile: imgFile, thumbFile: imgFile,
                              sourceAppName: "Figma", sourceAppBundleID: "com.figma.Desktop",
                              byteCount: imgData.count, pixelWidth: 420, pixelHeight: 200, hash: "mock-image"))

        items.append(ClipItem(kind: .link, text: "https://developer.apple.com/design/human-interface-guidelines",
                              sourceAppName: "Safari", sourceAppBundleID: "com.apple.Safari",
                              byteCount: 60, hash: "mock-link"))

        items.append(ClipItem(kind: .color, text: "#7C3AED",
                              sourceAppName: "Figma", sourceAppBundleID: "com.figma.Desktop",
                              byteCount: 7, hash: "mock-color"))

        items.append(ClipItem(kind: .text, text: "func applicationDidFinishLaunching(_ notification: Notification) {\n    ClipboardMonitor.shared.start()\n}",
                              sourceAppName: "Xcode", sourceAppBundleID: "com.apple.dt.Xcode",
                              byteCount: 100, hash: "mock-code"))

        var yesterday = ClipItem(kind: .text, text: "明天下午三點開會，記得帶簡報資料與樣品。",
                                 createdAt: Date().addingTimeInterval(-86400 - 3600),
                                 sourceAppName: "Messages", sourceAppBundleID: "com.apple.MobileSMS",
                                 byteCount: 60, hash: "mock-yesterday")
        yesterday.lastUsedAt = yesterday.createdAt
        yesterday.useCount = 3
        items.append(yesterday)

        for item in items.reversed() {
            store.ingest(item)
        }
    }
}
