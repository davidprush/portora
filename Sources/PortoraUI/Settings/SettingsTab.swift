// Theme, capture, how long clips stay, and the optional local model.
import SwiftUI
import PortoraCore

struct SettingsTab: View {
    @Environment(\.pal) private var p
    @ObservedObject var m: AppModel
    var body: some View { Flex.across { Flex { theme.flex(1); keep.flex(1) }.flex(1); Flex { capture.flex(1); model.flex(1) }.flex(1) } }
    static let themes: [(String, String)] = [("system", "System (default)"), ("dark", "Dark"), ("light", "Light"), ("huddy", "HUDdy"), ("huddy-slate", "HUDdy Slate")]
    var theme: some View {
        Panel("THEME", "WHOLE WINDOW") {
            VStack(alignment: .leading, spacing: 12) {
                Para("System follows macOS: Portora Dark when macOS is dark, Portora Light when macOS is light. System never resolves to HUDdy or HUDdy Slate.")
                themeChoices
                Spacer(minLength: 0)
            }
        }
    }
    @ViewBuilder var themeChoices: some View {
        if p.mac {
            HStack(spacing: 0) {
                ForEach(Self.themes, id: \.0) { id, name in
                    let on = m.choice == id
                    Button { m.setTheme(id) } label: {
                        Text(name).font(.ui(12, on ? .semibold : .regular)).foregroundStyle(on && !p.light ? Color.white : p.tx).lineLimit(1).fixedSize().padding(.horizontal, 11).padding(.vertical, 4)
                            .background { if on { RoundedRectangle(cornerRadius: 6).fill(p.light ? Color.white : Color(red: 0x63/255.0, green: 0x63/255.0, blue: 0x66/255.0)) } }.contentShape(Rectangle())
                    }.buttonStyle(.plain).accessibilityLabel(name + " theme").accessibilityAddTraits(on ? .isSelected : [])
                }
            }.padding(2).background(RoundedRectangle(cornerRadius: 8).fill(p.light ? Color.black.opacity(0.06) : Color.white.opacity(0.07)))
        } else {
            HStack(spacing: -1) {
                ForEach(Self.themes, id: \.0) { id, name in
                    let on = m.choice == id
                    Button { m.setTheme(id) } label: {
                        Text(name).font(.mono(11.5, .semibold)).foregroundStyle(on ? p.ac : p.t2).lineLimit(1).fixedSize().padding(.horizontal, 8).padding(.vertical, 4)
                            .background(on ? p.sel : .clear).overlay(Rectangle().strokeBorder(on ? p.ac : p.bs, lineWidth: 1)).contentShape(Rectangle())
                    }.buttonStyle(.plain).zIndex(on ? 1 : 0).accessibilityLabel(name + " theme").accessibilityAddTraits(on ? .isSelected : [])
                }
            }
        }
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
