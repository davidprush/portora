// What the Shelves tab and the shelf list can do. An edit is saved when the user moves on, and can be undone.
import Foundation
import PortoraCore

extension AppModel {
    var currentShelf: Shelf { book.shelf(shelf) ?? book.shelves[0] }
    var isEdited: Bool { guard let e = edit, let o = book.item(e.id) else { return false }; return e.title != o.title || e.note != o.note || e.body != o.body }

    /// Makes the selection point at things that still exist.
    func settle() {
        if book.shelf(shelf) == nil { shelf = book.shelves[0].id }
        if !currentShelf.items.contains(where: { $0.id == item }) { item = currentShelf.items.first?.id }
        edit = book.item(item)
    }
    func commitEdit() {
        guard isEdited, let e = edit else { return }
        attempt { try book.update(e.id, title: e.title, note: e.note, body: e.body, at: now()); edit = book.item(e.id) }
    }
    func select(shelf s: UUID, item i: UUID? = nil) { commitEdit(); shelf = s; item = i; open.insert(s); settle() }
    func toggle(_ s: UUID) { if open.remove(s) == nil { open.insert(s) } }

    func askNewShelf() {
        dialog = Dialog(title: "New shelf", text: "Give it a name.", ok: "Add shelf", field: "") { [unowned self] n in
            do { commitEdit(); let id = try book.addShelf(n, at: now()); select(shelf: id); tab = .shelves; return nil } catch { return error.localizedDescription }
        }
    }
    func askRename() {
        let s = currentShelf
        dialog = Dialog(title: "Rename “\(s.name)”", text: "Its items stay as they are.", ok: "Rename", field: s.name) { [unowned self] n in
            do { commitEdit(); try book.renameShelf(s.id, n, at: now()); return nil } catch { return error.localizedDescription }
        }
    }
    func askDeleteShelf() {
        let s = currentShelf
        dialog = Dialog(title: "Delete “\(s.name)”?", text: "This also removes its \(Text.count(s.items.count, "item")). You can undo it on the History tab.", ok: "Delete", bad: true) { [unowned self] _ in
            do { commitEdit(); try book.deleteShelf(s.id, at: now()); settle(); return nil } catch { return error.localizedDescription }
        }
    }
    func newItem(title: String = "New item", body: String = "") { attempt { commitEdit(); let i = ShelfItem(title: title, body: body, added: now()); try book.add(i, to: currentShelf.id, at: now()); item = i.id; open.insert(currentShelf.id); settle(); tab = .shelves } }
    func moveItem(to s: Shelf) { guard let i = item else { return }; attempt { commitEdit(); try book.move(i, to: s.id, at: now()); shelf = s.id; open.insert(s.id); settle(); say("Moved to \(s.name)") } }
    func deleteItem() { guard let i = item else { return }; attempt { edit = book.item(i); try book.delete(i, at: now()); settle(); say("Deleted. Undo brings it back.") } }

    /// Only a file the user drops on the window is ever read.
    func drop(_ urls: [URL]) -> Bool {
        guard let u = urls.first, u.isFileURL else { return false }
        if u.hasDirectoryPath { if tab == .settings { setModel(u.path); return true }; tell("Drop a text file", "Folders are only used on the Settings tab, for a local model."); return true }
        let most = tab == .logs ? LogReader.mostBytes : CaptureRules.mostBytes
        guard let n = try? u.resourceValues(forKeys: [.fileSizeKey]).fileSize, n <= most else { tell("That file is too large", "The limit here is \(Text.size(most))."); return true }
        guard let d = try? Data(contentsOf: u), let s = String(data: d, encoding: .utf8), !s.contains("\0") else { tell("That is not a text file", "Portora only takes plain text."); return true }
        if CaptureRules.hasSecret(s) { tell("Not added", "That file holds something that looks like a private key or an access token. Portora does not keep those."); return true }
        if tab == .logs { log = s } else { newItem(title: u.lastPathComponent, body: s) }
        return true
    }
}
