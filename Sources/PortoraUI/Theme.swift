// The two themes. Every colour in the window comes from here.
import SwiftUI

public struct Palette: Equatable, Sendable {
    public let id: String, name: String
    let bg, win, bar, sf, card, dim, bd, bs, tx, t2, mu, ac, gn, am, rd, pu, cy, pri, pt, sel: Color
    init(_ id: String, _ name: String, _ h: [UInt32]) {
        self.id = id; self.name = name
        let c = h.map { Color(.sRGB, red: Double($0 >> 16) / 255, green: Double($0 >> 8 & 255) / 255, blue: Double($0 & 255) / 255) }
        bg = c[0]; win = c[1]; bar = c[2]; sf = c[3]; card = c[4]; dim = c[5]; bd = c[6]; bs = c[7]; tx = c[8]; t2 = c[9]; mu = c[10]; ac = c[11]; gn = c[12]; am = c[13]; rd = c[14]; pu = c[15]; cy = c[16]; pri = c[17]; pt = c[18]; sel = c[19]
    }
    public static let huddy = Palette("huddy", "HUDdy", [0x04080f, 0x070d16, 0x0a1420, 0x0b1523, 0x0f1c2e, 0x0b1422, 0x1e3a5f, 0x2d5a8e, 0xebf5ff, 0x9dc0e0, 0x7fa3c7, 0x38bdf8, 0x34d399, 0xfbbf24, 0xfb7185, 0xc084fc, 0x22d3ee, 0x38bdf8, 0x04121f, 0x0d2c44])
    public static let slate = Palette("huddy-slate", "HUDdy Slate", [0x080b10, 0x0d1117, 0x11161e, 0x11161e, 0x161b22, 0x12161d, 0x30363d, 0x484f58, 0xe6edf3, 0xa9b3bf, 0x8d96a1, 0x4493f8, 0x3fb950, 0xd29922, 0xf85149, 0xbc8cff, 0x56d4dd, 0x2a74d8, 0xffffff, 0x152a45])
    public static func named(_ id: String) -> Palette { id == slate.id ? slate : huddy }
    func tone(_ t: Tone) -> Color { switch t { case .accent: ac; case .good: gn; case .warn: am; case .plum: pu; case .cyan: cy; case .bad: rd; case .plain: t2; case .muted: mu; case .text: tx } }
}
enum Tone: Sendable { case accent, good, warn, plum, cyan, bad, plain, muted, text }

private struct PaletteKey: EnvironmentKey { static let defaultValue = Palette.huddy }
extension EnvironmentValues { var pal: Palette { get { self[PaletteKey.self] } set { self[PaletteKey.self] = newValue } } }

extension Font {
    static func ui(_ s: CGFloat, _ w: Font.Weight = .regular) -> Font { .system(size: s, weight: w) }
    static func mono(_ s: CGFloat, _ w: Font.Weight = .medium) -> Font { .system(size: s, weight: w, design: .monospaced) }
}
