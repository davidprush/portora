// The looks. Every colour in the window comes from here.
// "system" (the default) follows macOS: the new Dark look when macOS is dark, the new Light look when macOS is light.
// It never resolves to HUDdy or HUDdy Slate. Dark, Light, HUDdy and HUDdy Slate are optional choices.
import SwiftUI
import AppKit

public struct Palette: Equatable, Sendable {
    public let id: String, name: String
    let bg, win, bar, sf, card, dim, bd, bs, tx, t2, mu, ac, gn, am, rd, pu, cy, pri, pt, sel: Color
    /// True for the new Dark and Light looks, which follow the macOS appearance.
    let mac: Bool, light: Bool
    init(_ id: String, _ name: String, _ h: [UInt32], mac: Bool = false, light: Bool = false, alpha: [Int: Double] = [:]) {
        self.id = id; self.name = name; self.mac = mac; self.light = light
        let c = h.enumerated().map { i, v in Color(.sRGB, red: Double(v >> 16) / 255, green: Double(v >> 8 & 255) / 255, blue: Double(v & 255) / 255, opacity: alpha[i] ?? 1) }
        bg = c[0]; win = c[1]; bar = c[2]; sf = c[3]; card = c[4]; dim = c[5]; bd = c[6]; bs = c[7]; tx = c[8]; t2 = c[9]; mu = c[10]; ac = c[11]; gn = c[12]; am = c[13]; rd = c[14]; pu = c[15]; cy = c[16]; pri = c[17]; pt = c[18]; sel = c[19]
    }
    public static let huddy = Palette("huddy", "HUDdy", [0x04080f, 0x070d16, 0x0a1420, 0x0b1523, 0x0f1c2e, 0x0b1422, 0x1e3a5f, 0x2d5a8e, 0xebf5ff, 0x9dc0e0, 0x7fa3c7, 0x38bdf8, 0x34d399, 0xfbbf24, 0xfb7185, 0xc084fc, 0x22d3ee, 0x38bdf8, 0x04121f, 0x0d2c44])
    public static let slate = Palette("huddy-slate", "HUDdy Slate", [0x080b10, 0x0d1117, 0x11161e, 0x11161e, 0x161b22, 0x12161d, 0x30363d, 0x484f58, 0xe6edf3, 0xa9b3bf, 0x8d96a1, 0x4493f8, 0x3fb950, 0xd29922, 0xf85149, 0xbc8cff, 0x56d4dd, 0x2a74d8, 0xffffff, 0x152a45])
    /// The new macOS-style looks. Translucent surfaces sit over the blurred desktop.
    public static let dark = Palette("dark", "Dark", [0x1e1e1e, 0x1e1e1e, 0x242427, 0x3a3a3c, 0x323236, 0x242426, 0xffffff, 0xffffff, 0xf5f5f7, 0xc7c7cc, 0x98989d, 0x0a84ff, 0x30d158, 0xffd60a, 0xff453a, 0xbf5af2, 0x64d2ff, 0x0a84ff, 0xffffff, 0x0a84ff], mac: true, alpha: [2: 0.55, 3: 0.55, 4: 0.50, 5: 0.45, 6: 0.11, 7: 0.18, 19: 0.30])
    public static let light = Palette("light", "Light", [0xf5f5f7, 0xf5f5f7, 0xfafafa, 0xffffff, 0xffffff, 0xececee, 0x000000, 0x000000, 0x1d1d1f, 0x3a3a3c, 0x6e6e73, 0x007aff, 0x248a3d, 0xa05a00, 0xd70015, 0x8944ab, 0x0071a4, 0x007aff, 0xffffff, 0x007aff], mac: true, light: true, alpha: [2: 0.58, 3: 0.72, 4: 0.56, 5: 0.55, 6: 0.10, 7: 0.16, 19: 0.16])
    public static func named(_ id: String) -> Palette { switch id { case slate.id: slate; case dark.id: dark; case light.id: light; default: huddy } }
    /// The look a saved choice draws. System follows macOS and never resolves to HUDdy or HUDdy Slate.
    public static func resolve(_ choice: String, systemDark: Bool) -> Palette {
        switch choice { case "dark": dark; case "light": light; case huddy.id: huddy; case slate.id: slate; default: systemDark ? dark : light }
    }
    /// macOS appearance as this app sees it: the per-app setting if one exists, otherwise the system setting.
    public static var systemIsDark: Bool {
        if let app = Bundle.main.bundleIdentifier, let s = UserDefaults.standard.persistentDomain(forName: app)?["AppleInterfaceStyle"] as? String { return s == "Dark" }
        return UserDefaults.standard.string(forKey: "AppleInterfaceStyle") == "Dark"
    }
    func tone(_ t: Tone) -> Color { switch t { case .accent: ac; case .good: gn; case .warn: am; case .plum: pu; case .cyan: cy; case .bad: rd; case .plain: t2; case .muted: mu; case .text: tx } }
    /// Chrome lettering: monospaced in HUDdy and HUDdy Slate, the system font in the new Dark and Light looks.
    func chrome(_ s: CGFloat, _ w: Font.Weight = .medium) -> Font { mac ? .system(size: s, weight: w) : .mono(s, w) }
    var hairline: CGFloat { mac ? 0.5 : 1 }
}
enum Tone: Sendable { case accent, good, warn, plum, cyan, bad, plain, muted, text }

private struct PaletteKey: EnvironmentKey { static let defaultValue = Palette.huddy }
extension EnvironmentValues { var pal: Palette { get { self[PaletteKey.self] } set { self[PaletteKey.self] = newValue } } }

extension Font {
    static func ui(_ s: CGFloat, _ w: Font.Weight = .regular) -> Font { .system(size: s, weight: w) }
    static func mono(_ s: CGFloat, _ w: Font.Weight = .medium) -> Font { .system(size: s, weight: w, design: .monospaced) }
    /// Code and log text, always monospaced.
    static func code(_ s: CGFloat, _ w: Font.Weight = .medium) -> Font { .system(size: s, weight: w, design: .monospaced) }
}

/// Native behind-window blur for the new Dark and Light looks. HUDdy and HUDdy Slate keep their painted window.
struct Backdrop: NSViewRepresentable {
    func makeNSView(context: Context) -> NSVisualEffectView { let v = NSVisualEffectView(); v.material = .hudWindow; v.blendingMode = .behindWindow; v.state = .active; return v }
    func updateNSView(_ v: NSVisualEffectView, context: Context) {}
}
/// Lets the desktop show through the window only while a macOS look is drawn, and pins the appearance for a fixed look.
struct WindowGlass: NSViewRepresentable {
    let mac: Bool, choice: String, light: Bool
    func makeNSView(context: Context) -> NSView { let v = NSView(); DispatchQueue.main.async { tune(v) }; return v }
    func updateNSView(_ v: NSView, context: Context) { DispatchQueue.main.async { tune(v) } }
    func tune(_ v: NSView) {
        guard let w = v.window else { return }
        w.isOpaque = !mac; if mac { w.backgroundColor = .clear }
        w.appearance = choice == "system" ? nil : NSAppearance(named: light ? .aqua : .darkAqua)
    }
}
