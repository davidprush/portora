// Clipboard history: a searchable list, the chosen clip, and what capture keeps.
import SwiftUI
import PortoraCore

extension ClipKind { var tone: Tone { switch self { case .block: .accent; case .sum: .plum; case .path: .cyan; case .log: .warn; case .link: .good; case .text: .plain } } }

struct TrayTab: View {
    @Environment(\.pal) private var p
    @ObservedObject var m: AppModel
    @FocusState private var searching: Bool
    var body: some View {
        Flex.across { list.flex(1.15); Flex { detail.flex(1.5); capture.flex(1) }.flex(1) }
            .onChange(of: m.focusSearch) { searching = true }
    }
    var list: some View {
        Panel("CLIPBOARD HISTORY", "NEWEST FIRST", brief: "NEWEST", inset: false) {
            Segments(["ALL"] + ClipKind.allCases.map { $0 == .sum ? "SUMS" : $0.label }, m.kind.map { ClipKind.allCases.firstIndex(of: $0)! + 1 } ?? 0) { i in m.kind = i == 0 ? nil : ClipKind.allCases[i - 1] }
        } content: {
            if m.tray.clips.isEmpty {
                Empty("Nothing here yet", m.settings.capture ? "Copy some text in any app and it appears here." : "Turn capture on to keep what you copy. Nothing is read from the clipboard before that.") {
                    HStack(spacing: 9) { if !m.settings.capture { Btn("Turn capture on", .primary) { m.setCapture(true) } }; if m.isFresh { Btn("Try it with sample data") { m.addSamples() } } }.padding(.top, 4)
                }
            } else {
                VStack(spacing: 0) {
                    Field("Search \(Text.count(m.tray.clips.count, "clip"))", $m.search, icon: true).focused($searching).padding(.horizontal, 12).padding(.vertical, 9)
                    p.bd.opacity(0.55).frame(height: 1)
                    let shown = m.shownClips, now = m.now(), current = m.currentClip?.id
                    if shown.isEmpty { Empty("No clip matches", "Try fewer words, or choose ALL.") }
                    else { Rows { ForEach(shown) { c in row(c, now, lit: c.id == current) } } }
                }
            }
        }
    }
    func row(_ c: Clip, _ now: Date, lit: Bool) -> some View {
        Row(lit: lit) { m.clip = c.id } _: {
            Pill(c.kind.tone, c.kind.label).frame(width: 78, alignment: .leading)
            Text(c.line).font(p.mac ? .ui(12.5) : .mono(12.5)).foregroundStyle(p.tx).lineLimit(1).truncationMode(.tail)
            Spacer(minLength: 6)
            if let s = m.book.pin(of: c.id)?.shelf.name { HStack(spacing: 4) { Image(systemName: "pin.fill").font(.system(size: 9)); Text(s).font(p.chrome(12)).lineLimit(1) }.foregroundStyle(p.gn).fixedSize().accessibilityElement(children: .ignore).accessibilityLabel("Pinned to \(s)") }
            Note(clock(c.date, now)).fixedSize()
        }
        .simultaneousGesture(TapGesture(count: 2).onEnded { m.copyClip(c) })
    }
    @ViewBuilder var detail: some View {
        if let c = m.currentClip {
            Panel("CLIP", "\(c.kind.label) · \(Text.count(Text.lineCount(c.text), "line").uppercased()) · \(Text.size(c.text.utf8.count).uppercased())") {
                VStack(spacing: 10) {
                    CodeView("Clip text", reading: c.text).boxed(p)
                    HStack(spacing: 8) {
                        Btn("Copy", .primary) { m.copyClip(c) }
                        if m.book.pin(of: c.id) != nil { Btn("Unpin") { m.unpin(c) } }
                        else { Pick("Pin to shelf") { ForEach(m.book.shelves) { s in Button(s.name) { m.pin(c, to: s) } } } }
                        Btn("Add to block") { m.addToBlock(c) }
                        Spacer(minLength: 0)
                        Btn("Delete", .bad) { m.deleteClip(c) }
                    }
                }
            }
        } else { Panel("CLIP") { Empty("No clip chosen", "The whole text of a clip shows here.") } }
    }
    var capture: some View {
        Panel("CAPTURE", m.settings.capture ? "ON" : "OFF UNTIL YOU TURN IT ON") {
            VStack(alignment: .leading, spacing: 10) {
                if m.refused { DotLine(.bad, "macOS is refusing clipboard access. Allow Portora in System Settings, Privacy & Security.") }
                else if m.settings.capture { DotLine(.good, m.skipped ?? "Text you copy is kept while Portora is open") }
                else { DotLine(.muted, "The clipboard is not being read") }
                DotLine(.accent, "Copies marked private by other apps are skipped")
                DotLine(.accent, "Private keys and access tokens it recognises are skipped")
                DotLine(.accent, m.settings.keep == .forever ? "Kept until you delete them, up to \(Tray.mostClips) clips" : "Kept \(m.settings.keep.label), up to \(Tray.mostClips) clips. Pinned clips stay.")
                Spacer(minLength: 0)
            }
        }
    }
}
