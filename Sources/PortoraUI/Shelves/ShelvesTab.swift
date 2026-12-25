// The chosen shelf and the chosen item.
import SwiftUI
import PortoraCore

struct ShelvesTab: View {
    @Environment(\.pal) private var p
    @ObservedObject var m: AppModel
    var body: some View { Flex.across { list.flex(1); editor.flex(1.6) }.onAppear { if m.edit == nil { m.settle() } } }
    var list: some View {
        let s = m.currentShelf
        return Panel(s.name.uppercased(), Text.count(s.items.count, "item").uppercased(), inset: false) {
            if s.items.isEmpty {
                Empty("This shelf is empty", "Pin a clip from the Tray, write a new item, or drop a text file on the window.") {
                    HStack(spacing: 9) { Btn("New item", .primary) { m.newItem() }; if m.isFresh { Btn("Try it with sample data") { m.addSamples() } } }.padding(.top, 4)
                }
            } else {
                Rows { ForEach(s.items) { i in Row(lit: i.id == m.item) { m.select(shelf: s.id, item: i.id) } _: {
                    Text(i.title).font(.ui(13.6, i.id == m.item ? .semibold : .regular)).foregroundStyle(p.tx).lineLimit(1); Spacer(minLength: 6)
                    if i.clip != nil { Image(systemName: "pin.fill").font(.system(size: 9)).foregroundStyle(p.gn).accessibilityLabel("Pinned from the Tray") }
                    Note(ClipKind.guess(i.body).label).fixedSize()
                } } }
            }
        }
    }
    func bind(_ k: WritableKeyPath<ShelfItem, String>) -> Binding<String> { Binding(get: { m.edit?[keyPath: k] ?? "" }, set: { v in if m.edit != nil, m.edit![keyPath: k] != v { m.edit![keyPath: k] = v } }) }
    @ViewBuilder var editor: some View {
        if let e = m.edit {
            Panel("ITEM", "ADDED \(clock(e.added, m.now()).uppercased())") {
                VStack(alignment: .leading, spacing: 7) {
                    Caption("TITLE"); Field("Title", bind(\.title)) { m.commitEdit() }
                    Caption("NOTE, OPTIONAL").padding(.top, 3); Field("Add a note", bind(\.note)) { m.commitEdit() }
                    Caption("BODY").padding(.top, 3); CodeView("Item body", bind(\.body)).id(e.id).boxed(p)
                    HStack(spacing: 8) {
                        Btn("Save changes", .primary) { m.commitEdit() }.disabled(!m.isEdited)
                        Btn("Copy") { m.copy(e.body, "“\(e.title)”") }.disabled(e.body.isEmpty); Btn("Add to block") { m.addToBlock(e) }.disabled(e.body.isEmpty)
                        Pick("Move to") { ForEach(m.book.shelves.filter { $0.id != m.currentShelf.id }) { s in Button(s.name) { m.moveItem(to: s) } } }
                        Spacer(minLength: 0); Btn("Delete", .bad) { m.deleteItem() }
                    }.padding(.top, 4)
                }
            }
        } else { Panel("ITEM") { Empty("No item chosen", "Choose an item to read or change it.") } }
    }
}
