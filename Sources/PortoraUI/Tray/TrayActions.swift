// What the Tray tab can do.
import Foundation
import PortoraCore

extension AppModel {
    var shownClips: [Clip] { tray.search(search, kind) }
    /// The clip on the right: the chosen one while it is in the list, otherwise the first.
    var currentClip: Clip? { let s = shownClips; return s.first { $0.id == clip } ?? s.first }

    func setCapture(_ on: Bool) {
        guard on != settings.capture else { return }
        settings.capture = on; skipped = nil; refused = clipboard.refused
        if on { startCapture(); say("Capture is on. The next text you copy is kept.") } else { stopCapture(); say("Capture is off") }
    }
    func capture() {
        guard settings.capture else { return }
        switch clipboard.look() {
        case .nothing: break
        case .skipped(.empty): break
        case .skipped(let why): skipped = "Last copy skipped: \(why.rawValue)"
        case .text(let t): tray.add(t, at: now()); skipped = nil; prune()
        }
    }
    func prune() { tray.prune(settings.keep, now: now(), pinned: book.pinned) }
    func copyClip(_ c: Clip) { copy(c.text, Text.count(Text.lineCount(c.text), "line")) }
    func deleteClip(_ c: Clip) {
        let all = shownClips, at = all.firstIndex { $0.id == c.id } ?? 0
        tray.delete(c.id); let left = shownClips; clip = left.isEmpty ? nil : left[min(at, left.count - 1)].id
        say(book.pin(of: c.id) == nil ? "Deleted one clip" : "Deleted the clip. Its shelf item stays.")
    }
    func askClear() {
        let n = tray.clips.count - tray.clips.filter { book.pinned.contains($0.id) }.count
        dialog = Dialog(title: "Clear \(Text.count(n, "unpinned clip"))?", text: "Pinned clips and shelf items stay. Cleared clips cannot be brought back.", ok: "Clear", bad: true) { [unowned self] _ in tray.clear(keeping: book.pinned); clip = nil; return nil }
    }
    func pin(_ c: Clip, to shelf: Shelf) { attempt { _ = try book.pin(c, to: shelf.id, at: now()); say("Pinned to \(shelf.name)") } }
    func unpin(_ c: Clip) { attempt { commitEdit(); try book.unpin(c.id, at: now()); settle(); say("Unpinned. Undo brings it back.") } }

    // MARK: sample data
    var isFresh: Bool { tray.clips.isEmpty && book.itemCount == 0 }
    var hasSamples: Bool { book.hasSamples || tray.clips.contains(where: \.sample) }
    func addSamples() {
        guard isFresh else { return }
        Sample.fill(&tray, &book, now: now()); clip = nil
        open = Set(book.shelves.filter { !$0.items.isEmpty }.prefix(3).map(\.id)); shelf = book.shelves.first { !$0.items.isEmpty }?.id; settle()
    }
    func removeSamples() { commitEdit(); tray.removeSamples(); book.removeSamples(at: now()); clip = nil; settle(); say("Removed the sample data") }
    func attempt(_ work: () throws -> Void) { do { try work() } catch { tell("That did not work", error.localizedDescription) } }
}
