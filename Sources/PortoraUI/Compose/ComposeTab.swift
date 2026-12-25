// Put a paste block together, read exactly what will be copied, and copy it.
import SwiftUI
import PortoraCore

extension Part.Kind { var tone: Tone { switch self { case .typed: .accent; case .shelf: .plum; case .ask: .warn } } }

struct ComposeTab: View {
    @Environment(\.pal) private var p
    @ObservedObject var m: AppModel
    var body: some View { Flex.across { Flex { parts.flex(1.2); edit.flex(1); add.fixed(121) }.flex(1); Flex { preview.flex(1.7); review.flex(1) }.flex(1.25) } }

    var parts: some View {
        Panel("PARTS", "IN ORDER", inset: false) {
            if m.draft.parts.isEmpty { Empty("An empty block", "Choose an item in the shelf list, or type a line below.") }
            else {
                let now = m.currentPart?.id, all = m.draft.parts
                Rows { ForEach(Array(all.enumerated()), id: \.element.id) { n, x in Row(lit: x.id == now) { m.part = x.id } _: {
                    Note("\(n + 1)", .muted).frame(width: 18, alignment: .leading); Pill(x.kind.tone, x.kind.label).frame(width: 60, alignment: .leading)
                    Text(x.title).font(.ui(13.4)).foregroundStyle(p.tx).lineLimit(1); Spacer(minLength: 6)
                    icon("arrow.up", "Move \(x.title) up", n > 0) { m.draft.move(x.id, by: -1) }; icon("arrow.down", "Move \(x.title) down", n < all.count - 1) { m.draft.move(x.id, by: 1) }; icon("xmark", "Remove \(x.title)", true) { m.removePart(x) }
                } } }
            }
        }
    }
    func icon(_ s: String, _ say: String, _ on: Bool, _ act: @escaping () -> Void) -> some View { Button(action: act) { Image(systemName: s).font(.system(size: 11, weight: .bold)).foregroundStyle(p.t2).frame(width: 20, height: 24).contentShape(Rectangle()) }.buttonStyle(.plain).disabled(!on).opacity(on ? 1 : 0.3).accessibilityLabel(say).help(say) }
    var edit: some View {
        Panel("PART TEXT", m.currentPart?.kind == .shelf ? "CHANGES STAY IN THIS BLOCK" : "") {
            if let x = m.currentPart { CodeView("Part text", Binding(get: { m.draft[x.id]?.text ?? "" }, set: { m.draft.edit(x.id, $0) })).id(x.id).boxed(p) }
            else { Empty("Nothing to edit", "The chosen part can be changed here.") }
        }
    }
    var add: some View {
        Panel("ADD") {
            VStack(spacing: 9) {
                HStack(spacing: 8) { Field("Type a line", $m.typed) { m.addTyped() }; Btn("Add line", wide: true) { m.addTyped() }.disabled(m.typed.allSatisfy(\.isWhitespace)).frame(width: 112) }
                HStack(spacing: 8) { Field("Question for a [y/n] prompt", $m.question) { m.addAsk() }; Btn("Insert [y/n]", wide: true) { m.addAsk() }.frame(width: 112) }
            }
        }
    }
    var preview: some View {
        Panel("PREVIEW", "EXACTLY WHAT IS COPIED", inset: false) { Segments(["PLAIN", "IN ( … )"], m.draft.wrapped ? 1 : 0) { m.draft.wrapped = $0 == 1 } } content: {
            let t = m.draft.text
            if t.isEmpty { Empty("Nothing to preview", "The whole block shows here before you copy it.") }
            else {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 0) {
                        ForEach(Array(t.components(separatedBy: "\n").enumerated()), id: \.offset) { n, l in
                            HStack(alignment: .firstTextBaseline, spacing: 12) { Note("\(n + 1)", .muted).frame(width: 26, alignment: .trailing); Text(verbatim: l.isEmpty ? " " : l).font(.code(12.5, .regular)).foregroundStyle(p.tx).textSelection(.enabled).fixedSize(horizontal: false, vertical: true); Spacer(minLength: 0) }.padding(.vertical, 2.5)
                        }
                    }.padding(.horizontal, 10).padding(.vertical, 9)
                }.background(p.dim)
            }
        }
    }
    var review: some View {
        Panel("REVIEW", "READ BEFORE YOU PASTE") {
            let f = Review.read(m.draft)
            if m.draft.text.isEmpty { Empty("Nothing to review", "Notes about risky or unreadable lines show here.") }
            else { ScrollView { VStack(alignment: .leading, spacing: 9) {
                ForEach(f) { x in DotLine(x.level == .stop ? .bad : x.level == .look ? .warn : .accent, x.text) }
                if !f.contains(where: { $0.level != .info }) { DotLine(.good, "No sudo, erasing, curly quotes or hidden characters found") }
                DotLine(.muted, "These notes come from reading the text. They cannot promise a block is safe.")
            } } }
        }
    }
}
