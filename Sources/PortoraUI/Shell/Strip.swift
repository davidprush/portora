// The row under the tabs: what the tab holds, and what can be done with it.
import SwiftUI
import PortoraCore

struct Strip: View {
    @ObservedObject var m: AppModel
    var body: some View {
        switch m.tab {
        case .tray:
            Pill(m.settings.capture ? .good : .muted, m.settings.capture ? "CAPTURE ON" : "CAPTURE OFF"); Pill(.accent, Text.count(m.tray.clips.count, "clip").uppercased()); Pill(.good, "\(m.book.pinned.count) PINNED")
            Spacer()
            Btn("Clear unpinned…") { m.askClear() }.disabled(m.tray.clips.allSatisfy { m.book.pinned.contains($0.id) })
            if m.settings.capture { Btn("Turn capture off") { m.setCapture(false) } } else { Btn("Turn capture on", .primary) { m.setCapture(true) } }
        case .shelves:
            Pill(.accent, m.currentShelf.name.uppercased()); Pill(.plain, Text.count(m.currentShelf.items.count, "item").uppercased()); if m.isEdited { Pill(.warn, "NOT SAVED YET") }
            Spacer()
            Btn("Rename shelf…") { m.askRename() }; Btn("Delete shelf…") { m.askDeleteShelf() }.disabled(m.book.shelves.count < 2); Btn("New item", .primary) { m.newItem() }
        case .compose:
            Pill(.accent, Text.count(m.draft.parts.count, "part").uppercased()); Pill(.plain, Text.count(Text.lineCount(m.draft.text), "line").uppercased()); Pill(.good, "NEVER RUN HERE")
            Spacer()
            Btn("Clear…") { m.askClearBlock() }.disabled(m.draft.parts.isEmpty); Btn("Copy block", .primary) { m.copyBlock() }.disabled(m.draft.text.isEmpty)
        case .logs:
            let r = m.report
            Pill(.plain, Text.count(r.total, "line").uppercased()); if r.count(.error) > 0 { Pill(.bad, Text.count(r.count(.error), "error").uppercased()) }; if r.count(.warning) > 0 { Pill(.warn, Text.count(r.count(.warning), "warning").uppercased()) }; Pill(.muted, "NOT SAVED")
            Spacer()
            Btn("Clear") { m.log = "" }.disabled(m.log.isEmpty); Btn("Paste log", .primary) { m.pasteLog() }
        case .history:
            Pill(.accent, Text.count(m.book.history.all.count, "change").uppercased()); if m.book.history.undone > 0 { Pill(.warn, "\(m.book.history.undone) UNDONE") }
            Spacer()
            Btn("Clear history…") { m.askClearHistory() }.disabled(m.book.history.all.isEmpty); Btn("Redo") { m.redo() }.disabled(!m.book.history.canRedo); Btn("Undo", .primary) { m.undo() }.disabled(!m.book.history.canUndo)
        case .settings:
            Pill(.good, "ON THIS MAC ONLY"); if m.hasSamples { Pill(.warn, "SAMPLE DATA") }
            Spacer()
            if m.hasSamples { Btn("Remove sample data") { m.removeSamples() } } else if m.isFresh { Btn("Add sample data") { m.addSamples() } }
            Btn("Show data folder") { m.showData() }
        }
    }
}
