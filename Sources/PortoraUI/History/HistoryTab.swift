// Every change to shelves and pins, with what it looked like before and after.
import SwiftUI
import PortoraCore

extension Change.Kind { var tone: Tone { switch self { case .add, .pin: .good; case .edit: .accent; case .move: .plum; case .delete: .bad; case .shelf: .cyan } } }

struct HistoryTab: View {
    @Environment(\.pal) private var p
    @ObservedObject var m: AppModel
    var body: some View { Flex.across { list.flex(1.2); detail.flex(1) } }
    var list: some View {
        Panel("SHELF CHANGES", "NEWEST FIRST", inset: false) {
            if m.changes.isEmpty { Empty("No changes yet", "Changes to shelves and pins show here, and can be undone one at a time. Deleted clips are not part of this list.") }
            else {
                let now = m.now(), current = m.currentChange?.id
                Rows { ForEach(m.changes) { c in
                    let off = m.book.history.isUndone(c)
                    Row(lit: c.id == current) { m.change = c.id } _: {
                        Pill(off ? .muted : c.kind.tone, off ? "UNDONE" : c.kind.label).frame(width: 78, alignment: .leading)
                        Text(c.label).font(.ui(13.4)).foregroundStyle(off ? p.mu : p.tx).strikethrough(off).lineLimit(1); Spacer(minLength: 6); Note(clock(c.date, now)).fixedSize()
                    }
                } }
            }
        }
    }
    @ViewBuilder var detail: some View {
        if let c = m.currentChange {
            Panel("WHAT CHANGED", c.kind.label) {
                Flex(spacing: 10) { part("BEFORE", c.beforeText); part("AFTER", c.afterText) }
            }
        } else { Panel("WHAT CHANGED") { Empty("Nothing to compare", "Choose a change to see it before and after.") } }
    }
    func part(_ t: String, _ s: String) -> some View { VStack(alignment: .leading, spacing: 6) { Caption(t); CodeView(t.capitalized, reading: s.isEmpty ? "(nothing)" : s).boxed(p) } }
}
