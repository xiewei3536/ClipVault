import SwiftUI
import AppKit

enum Theme {
    static let accent = Color(red: 0.42, green: 0.36, blue: 0.95)
    static let accent2 = Color(red: 0.68, green: 0.34, blue: 0.96)

    static var accentGradient: LinearGradient {
        LinearGradient(colors: [accent, accent2], startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    static func panelBackground(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(red: 0.075, green: 0.085, blue: 0.12)
                        : Color(red: 0.985, green: 0.985, blue: 0.995)
    }

    static func kindColor(_ kind: ClipKind) -> Color {
        switch kind {
        case .text:     return Color(red: 0.25, green: 0.52, blue: 0.96)
        case .richText: return Color(red: 0.48, green: 0.40, blue: 0.95)
        case .image:    return Color(red: 0.98, green: 0.55, blue: 0.25)
        case .link:     return Color(red: 0.10, green: 0.66, blue: 0.72)
        case .file:     return Color(red: 0.28, green: 0.68, blue: 0.42)
        case .color:    return Color(red: 0.93, green: 0.35, blue: 0.55)
        }
    }

    static func kindGradient(_ kind: ClipKind) -> LinearGradient {
        let base = kindColor(kind)
        return LinearGradient(colors: [base, base.opacity(0.72)],
                              startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}

/// NSVisualEffectView wrapper for the frosted panel background.
struct VisualEffectBackground: NSViewRepresentable {
    var material: NSVisualEffectView.Material = .popover
    var blending: NSVisualEffectView.BlendingMode = .behindWindow

    func makeNSView(context: Context) -> NSVisualEffectView {
        let v = NSVisualEffectView()
        v.material = material
        v.blendingMode = blending
        v.state = .active
        return v
    }

    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {
        nsView.material = material
        nsView.blendingMode = blending
    }
}

/// Small keycap-styled hint, e.g. ⌘V.
struct KeyCap: View {
    let text: String
    var body: some View {
        Text(text)
            .font(.system(size: 10, weight: .semibold, design: .rounded))
            .foregroundStyle(.secondary)
            .padding(.horizontal, 5)
            .padding(.vertical, 2)
            .background(
                RoundedRectangle(cornerRadius: 4, style: .continuous)
                    .fill(Color.primary.opacity(0.06))
                    .overlay(
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .strokeBorder(Color.primary.opacity(0.12), lineWidth: 0.5)
                    )
            )
    }
}

struct HintPair: View {
    let key: String
    let label: String
    var body: some View {
        HStack(spacing: 4) {
            KeyCap(text: key)
            Text(label)
                .font(.system(size: 10.5))
                .foregroundStyle(.secondary)
        }
    }
}

extension View {
    /// Standard icon button that appears on row hover.
    func rowActionStyle(color: Color = .secondary) -> some View {
        self
            .font(.system(size: 11.5, weight: .semibold))
            .foregroundStyle(color)
            .frame(width: 24, height: 24)
            .background(Circle().fill(Color.primary.opacity(0.07)))
            .contentShape(Circle())
    }
}
