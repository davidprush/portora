// What the Compose tab can do. Copying is the last step: Portora never runs a block.
import PortoraCore

extension AppModel {
    var currentPart: Part? { draft[part] ?? draft.parts.last }
    func addTyped() { guard !typed.allSatisfy(\.isWhitespace) else { return }; part = draft.add(.typed, ShelfItem.title(for: typed), typed); typed = "" }
    func addAsk() { part = draft.addAsk(question) }
    func addToBlock(_ i: ShelfItem) { part = draft.add(.shelf, i.title, i.body); say("Added “\(i.title)” to the block") }
    func addToBlock(_ c: Clip) { part = draft.add(.shelf, ShelfItem.title(for: c.text), c.text); say("Added to the block") }
    func removePart(_ p: Part) { draft.remove(p.id); if part == p.id { part = nil } }
    func copyBlock() { let t = draft.text; if !t.isEmpty { copy(t, "the block, \(Text.count(Text.lineCount(t), "line"))") } }
    func askClearBlock() { dialog = Dialog(title: "Clear this block?", text: "Its \(Text.count(draft.parts.count, "part")) will be removed. Shelf items stay.", ok: "Clear", bad: true) { [unowned self] _ in draft.clear(); part = nil; return nil } }
}
