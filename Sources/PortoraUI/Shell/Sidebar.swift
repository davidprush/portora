// The shelf list, on every tab. On Compose, choosing an item adds it to the block.
import SwiftUI
import PortoraCore

struct Sidebar: View {
    @Environment(\.pal) private var p
    @ObservedObject var m: AppModel
    var body: some View {
        let q = m.filter.trimmingCharacters(in: .whitespaces)
        VStack(alignment: .leading, spacing: 9) {
            HStack { Text("SHELVES").font(p.chrome(11.5, .semibold)).foregroundStyle(p.mac ? p.mu : p.ac); Spacer(); Note(Text.count(m.book.itemCount, "item")) }
            Field("Filter shelves", $m.filter, icon: true)
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    ForEach(m.book.shelves) { s in
                        let hits = q.isEmpty ? s.items : s.items.filter { Text.matches(q, $0.title, $0.note, $0.body, s.name) }
                        if q.isEmpty || !hits.isEmpty || Text.matches(q, s.name) {
                            head(s, hits.count, open: m.open.contains(s.id) || !q.isEmpty)
                            if m.open.contains(s.id) || !q.isEmpty { ForEach(hits) { row($0, s) } }
                        }
                    }
                }
            }.frame(maxHeight: .infinity)
            p.bd.frame(height: p.hairline)
            Note(m.tab == .compose ? "Choose an item to add it" : "Kept on this Mac only")
            HStack(spacing: 8) { Btn("New shelf…", wide: true) { m.askNewShelf() }; Btn("New item", wide: true) { m.newItem() } }
        }.padding(12)
    }
    func head(_ s: Shelf, _ n: Int, open: Bool) -> some View {
        HStack(spacing: 6) {
            Button { m.toggle(s.id) } label: { Image(systemName: open ? "chevron.down" : "chevron.right").font(.system(size: 9, weight: .bold)).foregroundStyle(p.ac).frame(width: 16, height: 27).contentShape(Rectangle()) }.buttonStyle(.plain).accessibilityLabel((open ? "Close " : "Open ") + s.name)
            Button { if m.tab == .compose { m.toggle(s.id) } else { m.select(shelf: s.id); m.tab = .shelves } } label: { HStack { Text(s.name).font(.ui(13.4, .semibold)).foregroundStyle(p.tx).lineLimit(1); Spacer(minLength: 4); Note("\(n)") }.frame(height: 27).contentShape(Rectangle()) }.buttonStyle(.plain)
        }
    }
    func row(_ i: ShelfItem, _ s: Shelf) -> some View {
        let lit = m.tab == .shelves && m.item == i.id
        return Button { if m.tab == .compose { m.addToBlock(i) } else { m.select(shelf: s.id, item: i.id); m.tab = .shelves } } label: {
            HStack(spacing: 6) { Text(i.title).font(.ui(13)).foregroundStyle(lit ? p.tx : p.t2).lineLimit(1); Spacer(minLength: 4); if m.tab == .compose { Image(systemName: "plus").font(.system(size: 10, weight: .bold)).foregroundStyle(p.ac) } }
                .padding(.leading, 22).padding(.trailing, 4).frame(height: 26).background(lit ? p.sel : .clear).overlay(alignment: .leading) { if lit { p.ac.frame(width: 3) } }.contentShape(Rectangle())
        }.buttonStyle(.plain).help(i.title).accessibilityLabel(m.tab == .compose ? "Add \(i.title) to the block" : i.title)
    }
}
