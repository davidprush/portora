// What the Logs tab can do.
import Foundation
import PortoraCore

extension AppModel {
    func logChanged() {
        writing?.cancel(); writing = nil; summary = .none; reading?.cancel()
        let t = log
        reading = Task {
            try? await Task.sleep(for: .milliseconds(t.utf8.count > 100_000 ? 250 : 40))
            if Task.isCancelled { return }
            let work = Task.detached(priority: .userInitiated) { LogReader.read(t) }
            let r = await withTaskCancellationHandler { await work.value } onCancel: { work.cancel() }
            if !Task.isCancelled { report = r }
        }
    }
    func pasteLog() {
        guard let s = clipboard.read(), !s.isEmpty else { tell("No text on the clipboard", "Copy the log in your terminal first."); return }
        guard s.utf8.count <= LogReader.mostBytes else { tell("That log is too large", "The limit is \(Text.size(LogReader.mostBytes)). Copy the last part of it."); return }
        log = s
    }
    var shownLines: [LogLine] { report.lines.filter { logKind == nil || $0.kind == logKind } }
    func copyLines() { copy(report.text(logKind), Text.count(shownLines.count, "useful line")) }
    func pinLines(to s: Shelf) { attempt { commitEdit(); let i = ShelfItem(title: "Log lines, " + clock(now(), .distantPast), body: report.text(logKind), added: now()); try book.add(i, to: s.id, at: now()); say("Added to \(s.name)") } }

    var canSummarize: Bool { if case .ready = model, summarizer != nil, !report.lines.isEmpty, summary != .working { return true }; return false }
    func summarize() {
        guard canSummarize, case .ready(let m) = model, let w = summarizer else { return }
        summary = .working; let given = report.excerpt()
        writing = Task {
            do { let s = try await w.summarize(given, model: m); if !Task.isCancelled { summary = .ready(s) } }
            catch { if !Task.isCancelled { summary = .failed(error.localizedDescription) } }
        }
    }
    func stopSummary() { writing?.cancel(); writing = nil; summary = .none }
}
