// Theme, capture, how long clips stay, and the optional local model.
import SwiftUI
import PortoraCore

struct SettingsTab: View {
    @Environment(\.pal) private var p
    @ObservedObject var m: AppModel
    var body: some View { Flex.across { Flex { theme.flex(1); keep.flex(1) }.flex(1); Flex { capture.flex(1); model.flex(1) }.flex(1) } }
    var theme: some View {
        Panel("THEME", "WHOLE WINDOW") {
            HStack(spacing: 12) { swatch(.huddy); swatch(.slate) }
        }
    }
    func swatch(_ t: Palette) -> some View {
        Button { m.setTheme(t) } label: {
            VStack(alignment: .leading, spacing: 10) {
                VStack(alignment: .leading, spacing: 7) {
                    HStack(spacing: 6) { Rectangle().fill(t.cy).frame(width: 7, height: 7); Text("SAMPLE CARD").font(.mono(11, .semibold)).foregroundStyle(t.tx).lineLimit(1) }
                    HStack(spacing: 6) { ForEach(Array([t.ac, t.gn, t.am, t.rd, t.pu].enumerated()), id: \.offset) { Capsule().fill($1).frame(height: 7) } }
                    Text("Text on this theme").font(.ui(12.5)).foregroundStyle(t.t2).lineLimit(1); Spacer(minLength: 0)
                }.padding(11).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading).background(t.card).overlay(Rectangle().strokeBorder(t.bd)).overlay(Corners().fill(t.ac))
                Choice(t.name, m.palette == t, round: true) { m.setTheme(t) }.allowsHitTesting(false)
            }.padding(10).background(m.palette == t ? p.sel : p.dim).overlay(RoundedRectangle(cornerRadius: 5).strokeBorder(m.palette == t ? p.ac : p.bd, lineWidth: 1)).contentShape(Rectangle())
        }.buttonStyle(.plain).accessibilityLabel(t.name + " theme").accessibilityAddTraits(m.palette == t ? .isSelected : [])
    }
    var keep: some View {
        Panel("RETENTION", "HOW LONG CLIPS STAY") {
            VStack(alignment: .leading, spacing: 4) {
                ForEach(Keep.allCases, id: \.self) { k in Choice(k == .forever ? "Until I delete them" : k.label, m.settings.keep == k, round: true) { m.setKeep(k) } }
                Para("At most \(Tray.mostClips) clips are kept. Pinned clips and shelf items stay until you remove them.").padding(.top, 6)
                Spacer(minLength: 0)
            }
        }
    }
    var capture: some View {
        Panel("CAPTURE", "CLIPBOARD") {
            VStack(alignment: .leading, spacing: 9) {
                Choice("Keep the text I copy", m.settings.capture) { m.setCapture(!m.settings.capture) }
                Para("Off until you turn it on. It works only while Portora is open, and closing the window does not stop it. It stays on the next time you open Portora.")
                if m.refused { DotLine(.bad, "macOS is refusing clipboard access. Allow Portora in System Settings, Privacy & Security.") }
                DotLine(.accent, "Only text is kept, never pictures or files")
                DotLine(.accent, "Skipped: private copies, private keys, access tokens, and text over 256 KB")
                Spacer(minLength: 0)
            }
        }
    }
    var model: some View {
        Panel("LOCAL MODEL", "MLX, OPTIONAL") {
            VStack(alignment: .leading, spacing: 9) {
                switch m.model {
                case .none: DotLine(.muted, "No model folder chosen"); Para("Only the summary on the Logs tab uses a model. Choose a folder that holds an MLX language model already on this Mac. Portora never looks for one by itself and never downloads one.")
                case .bad(let why): DotLine(.bad, why); Para("Everything except the written summary still works.")
                case .ready(let x): DotLine(.good, "\(x.name) · \(Text.size(x.bytes))"); Para("It is loaded for each summary and let go afterwards.")
                }
                if let f = m.settings.modelFolder { Text(verbatim: f).font(.mono(12)).foregroundStyle(p.t2).lineLimit(1).truncationMode(.middle).textSelection(.enabled) }
                Spacer(minLength: 0)
                HStack(spacing: 8) { Btn("Choose model folder…", m.settings.modelFolder == nil ? .primary : .plain) { m.chooseModel() }; if m.settings.modelFolder != nil { Btn("Check again") { m.checkModel() }; Btn("Stop using it") { m.setModel(nil) } } }
            }
        }
    }
}
