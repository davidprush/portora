// The window: title bar, tabs, shelf list, action row, the chosen tab, and the status bar.
import SwiftUI
import PortoraCore

public struct RootView: View {
    @ObservedObject var m: AppModel
    var lights = false   // pictures draw the window buttons that a real window already has
    public init(_ m: AppModel, lights: Bool = false) { self.m = m; self.lights = lights }
    public var body: some View {
        let p = m.palette
        VStack(spacing: 0) {
            TitleBar(m: m, lights: lights)
            Header(m: m)
            HStack(spacing: 0) {
                Sidebar(m: m).frame(width: 262).background(p.mac ? (p.light ? Color(white: 0.96).opacity(0.40) : Color(red: 0.157, green: 0.157, blue: 0.173).opacity(0.38)) : .clear)
                p.bd.frame(width: p.hairline)
                VStack(spacing: 0) {
                    HStack(spacing: 9) { Strip(m: m) }.padding(.horizontal, 13).frame(height: 43)
                    p.bd.frame(height: p.hairline)
                    page.padding(.horizontal, 13).padding(.vertical, 12).frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
            StatusBar(m: m)
        }
        .background { if p.mac { ZStack { Backdrop(); p.win.opacity(p.light ? 0.66 : 0.74) } } else { p.win } }
        .background(WindowGlass(mac: p.mac, choice: m.choice, light: p.light))
        .overlay { if let d = m.dialog { DialogView(m: m, d: d) } }
        .environment(\.pal, p).foregroundStyle(p.tx).tint(p.ac).preferredColorScheme(p.mac && p.light ? .light : .dark)
        .dropDestination(for: URL.self) { u, _ in m.drop(u) }
    }
    @ViewBuilder var page: some View {
        switch m.tab {
        case .tray: TrayTab(m: m); case .shelves: ShelvesTab(m: m); case .compose: ComposeTab(m: m)
        case .logs: LogsTab(m: m); case .history: HistoryTab(m: m); case .settings: SettingsTab(m: m)
        }
    }
}
struct TitleBar: View {
    @Environment(\.pal) private var p
    @ObservedObject var m: AppModel
    let lights: Bool
    var body: some View {
        ZStack {
            p.bar
            Text("Portora").font(.ui(13.5, .semibold)).foregroundStyle(p.t2)
            HStack(spacing: 6) {
                if lights { HStack(spacing: 9) { ForEach([0xff5f57, 0xfebc2e, 0x28c840], id: \.self) { c in Circle().fill(Color(red: Double(c >> 16) / 255, green: Double(c >> 8 & 255) / 255, blue: Double(c & 255) / 255)).frame(width: 12, height: 12) } }.padding(.leading, 16) }
                Spacer()
            }.padding(.trailing, 12)
        }.frame(height: 33).overlay(alignment: .bottom) { if !p.mac { p.bd.frame(height: 1).offset(y: 1) } }.padding(.bottom, 1)
    }
}
struct Logo: View { // a tray with something being put into it
    @Environment(\.pal) private var p
    var body: some View {
        Canvas { c, s in
            c.scaleBy(x: s.width / 40, y: s.height / 40)
            let r = Path(roundedRect: CGRect(x: 1, y: 1, width: 38, height: 38), cornerRadius: 9)
            c.fill(r, with: .color(p.sf)); c.stroke(r, with: .color(p.bs))
            func line(_ a: [(Double, Double)], _ k: Color) { var q = Path(); q.addLines(a.map { CGPoint(x: $0.0, y: $0.1) }); c.stroke(q, with: .color(k), style: StrokeStyle(lineWidth: 2.2, lineCap: .round, lineJoin: .round)) }
            line([(7, 22), (7, 31), (33, 31), (33, 22)], p.ac); line([(7, 22), (14, 22), (16, 26), (24, 26), (26, 22), (33, 22)], p.ac)
            line([(20, 8), (20, 19)], p.am); line([(15.5, 14.5), (20, 19), (24.5, 14.5)], p.am)
        }.frame(width: 40, height: 40).accessibilityHidden(true)
    }
}
struct Header: View {
    @Environment(\.pal) private var p
    @ObservedObject var m: AppModel
    var body: some View {
        HStack(spacing: 11) {
            Logo()
            VStack(alignment: .leading, spacing: 0) { Text("Portora").font(.ui(22, .bold)).kerning(-0.4); Note("Handoff tray") }.fixedSize().frame(width: 118, alignment: .leading)
            HStack(spacing: 14) {
                ForEach(Tab.allCases, id: \.self) { t in
                    Button { m.go(t) } label: {
                        Text(p.mac ? t.rawValue.capitalized : t.label).font(p.chrome(12.5, p.mac && m.tab == t ? .semibold : .semibold)).foregroundStyle(p.mac && m.tab == t ? Color.white : m.tab == t ? p.ac : p.t2).fixedSize().padding(.horizontal, 10).padding(.vertical, p.mac ? 5 : 8)
                            .background { if p.mac && m.tab == t { RoundedRectangle(cornerRadius: 7).fill(p.ac) } }
                            .overlay(alignment: .bottom) { if m.tab == t && !p.mac { p.ac.frame(height: 3) } }.contentShape(Rectangle())
                    }.buttonStyle(.plain).accessibilityAddTraits(m.tab == t ? [.isSelected] : [])
                }
            }.frame(maxWidth: .infinity)
            Button { m.setCapture(!m.settings.capture) } label: {
                VStack(alignment: .trailing, spacing: 1) { Text("CAPTURE").font(p.chrome(11.5, .semibold)).foregroundStyle(p.mu); HStack(spacing: 5) { Dot(m.settings.capture ? .good : .muted); Text(m.settings.capture ? "On" : "Off").font(.ui(13, .bold)) } }.contentShape(Rectangle())
            }.buttonStyle(.plain).frame(width: 118, alignment: .trailing).help("Turn clipboard capture on or off").accessibilityLabel("Capture").accessibilityValue(m.settings.capture ? "on" : "off")
        }.padding(.horizontal, 16).frame(height: 59).background(p.mac ? p.bar : .clear).overlay(alignment: .bottom) { p.bd.frame(height: p.hairline).offset(y: 1) }.padding(.bottom, 1)
    }
}
struct StatusBar: View {
    @Environment(\.pal) private var p
    @ObservedObject var m: AppModel
    var body: some View {
        HStack(spacing: 16) {
            item("CAPTURE", m.settings.capture ? "on" : "off", m.settings.capture ? p.gn : p.ac); item("CLIPS", "\(m.tray.clips.count)"); item("PINNED", "\(m.book.pinned.count)"); item("SHELVES", "\(m.book.shelves.count)")
            item("KEEP", m.settings.keep.label); item("MODEL", m.modelLabel); item("NETWORK", "not used", p.gn)
            Spacer(minLength: 8)
            if let s = m.store.problem { Text(s).font(p.chrome(12)).foregroundStyle(p.rd).lineLimit(1) } else if let s = m.said { Text(s).font(p.chrome(12)).foregroundStyle(p.gn).lineLimit(1).layoutPriority(-1) }
        }.padding(.horizontal, 13).frame(height: 27).background(p.bar).overlay(alignment: .top) { p.bd.frame(height: p.hairline) }
    }
    func item(_ a: String, _ b: String, _ c: Color? = nil) -> some View { HStack(spacing: 5) { Text(a).font(p.chrome(11.5, .bold)).foregroundStyle(c ?? p.ac); Text(b).font(p.chrome(12)).foregroundStyle(p.t2).lineLimit(1) }.fixedSize() }
}
struct DialogView: View {
    @Environment(\.pal) private var p
    @ObservedObject var m: AppModel
    let d: Dialog
    @State private var text = ""
    @State private var wrong: String?
    @FocusState private var typing: Bool
    var body: some View {
        ZStack {
            Color.black.opacity(0.55).contentShape(Rectangle()).onTapGesture {}
            VStack(alignment: .leading, spacing: 13) {
                Text(d.title).font(.ui(16, .bold)).foregroundStyle(p.tx).fixedSize(horizontal: false, vertical: true)
                Para(d.text)
                if d.field != nil { TextField("", text: $text, prompt: Text("Name").foregroundStyle(p.mu)).textFieldStyle(.plain).font(.ui(14)).focused($typing).onSubmit(done).padding(.horizontal, 10).frame(height: 32).boxed(p).accessibilityLabel("Name") }
                if let w = wrong { Text(w).font(.ui(13, .semibold)).foregroundStyle(p.rd) }
                HStack(spacing: 9) {
                    Spacer()
                    if d.action != nil { Btn("Cancel") { m.dialog = nil }.keyboardShortcut(.cancelAction) }
                    Btn(d.ok, d.bad ? .bad : .primary, action: done).keyboardShortcut(.defaultAction)
                }
            }
            .padding(18).frame(width: 440).background(p.mac ? p.win : p.card).background(p.card).overlay(RoundedRectangle(cornerRadius: p.mac ? 12 : 4).strokeBorder(p.bs, lineWidth: p.mac ? 0.5 : 1)).overlay { if !p.mac { Corners().fill(p.ac).allowsHitTesting(false) } }
            .accessibilityAddTraits(.isModal)
        }.onAppear { text = d.field ?? ""; typing = d.field != nil }
    }
    func done() { if let a = d.action { if let w = a(text) { wrong = w; return } }; m.dialog = nil }
}
