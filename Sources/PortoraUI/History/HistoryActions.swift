// Undo and redo for shelves and pins.
import PortoraCore

extension AppModel {
    var changes: [Change] { book.history.all.reversed() }
    /// The change on the right: the chosen one, otherwise the next one Undo would take back.
    var currentChange: Change? { let c = changes; return c.first { $0.id == change } ?? c.first { !book.history.isUndone($0) } ?? c.first }
    func undo() { commitEdit(); if let c = book.undo() { change = c.id; settle(); say("Undone: \(c.label)") } }
    func redo() { commitEdit(); if let c = book.redo() { change = c.id; settle(); say("Redone: \(c.label)") } }
    func askClearHistory() { dialog = Dialog(title: "Clear the history?", text: "Your shelves stay as they are now. Earlier changes can no longer be undone, and text you deleted from shelves is gone for good.", ok: "Clear", bad: true) { [unowned self] _ in commitEdit(); book.clearHistory(); change = nil; return nil } }
}
