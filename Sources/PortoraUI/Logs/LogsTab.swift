// A pasted log, its useful lines, and an optional summary written on this Mac.
import SwiftUI
import PortoraCore

extension LogLine.Kind { var tone: Tone { switch self { case .error: .bad; case .warning: .warn; case .result: .good; case .file: .cyan } } }

struct LogsTab: View {
    @Environment(\.pal) private var p
    @ObservedObject var m: AppModel
    var body: some View { Flex.across { pasted.flex(1); Flex { useful.flex(1.85); summary.flex(1) }.flex(1.25) } }
    var written: LogSummary? { if case .ready(let s) = m.summary { s } else { nil } }
    var pasted: some View {
        Panel("PASTED LOG", "NOT SAVED") {
            ZStack {
                CodeView("Pasted log", $m.log).boxed(p)
                if m.log.isEmpty { Empty("Paste a terminal log here", "Press ⌘V, use Paste log, or drop a text file.") { Btn("Use a sample log") { m.log = Sample.log }.padding(.top, 4) } .frame(maxHeight: 170) }
            }
        }
    }
    var useful: some View {
        let shown = m.shownLines
        return Panel("USEFUL LINES", m.report.total == 0 ? "" : "\(shown.count) OF \(m.report.total)", brief: m.report.total == 0 ? "" : "\(shown.count)/\(m.report.total)", inset: false) {
            Segments(["ALL", "ERRORS", "WARNINGS", "RESULTS", "FILES"], m.logKind.map { LogLine.Kind.allCases.firstIndex(of: $0)! + 1 } ?? 0) { m.logKind = $0 == 0 ? nil : LogLine.Kind.allCases[$0 - 1] }
        } content: {
            if shown.isEmpty { Empty(m.log.isEmpty ? "Nothing to read yet" : "No such lines", m.log.isEmpty ? "Errors, warnings, results and files show here." : "The log has no lines of this kind that Portora recognises.") }
            else {
                VStack(spacing: 0) {
                    Rows { ForEach(shown) { l in HStack(alignment: .firstTextBaseline, spacing: 10) {
                        Pill(l.kind.tone, l.kind.label).frame(width: 72, alignment: .leading)
                        Text(verbatim: l.text).font(.mono(12.5)).foregroundStyle(p.tx).textSelection(.enabled).fixedSize(horizontal: false, vertical: true); Spacer(minLength: 6)
                        if l.times > 1 { Note("×\(l.times)", .warn).fixedSize() }
                        Note("line \(l.number)", .muted).fixedSize()
                    }.padding(.horizontal, 12).padding(.vertical, 7).overlay(alignment: .bottom) { p.bd.opacity(0.55).frame(height: 1) }.rowEdge(line: 15, pad: 7) } }.endsOnWholeRow("useful", over: p.card)
                    HStack(spacing: 8) { Btn("Copy these lines") { m.copyLines() }; Pick("Add to shelf") { ForEach(m.book.shelves) { s in Button(s.name) { m.pinLines(to: s) } } }; Spacer() }.padding(.horizontal, 12).padding(.vertical, 9).overlay(alignment: .top) { p.bd.frame(height: 1) }
                }
            }
        }
    }
    var summary: some View {
        Panel("SUMMARY", written.map { "BY \($0.model) IN \(String(format: "%.1f", $0.seconds)) S" } ?? "WRITTEN ON THIS MAC, OPTIONAL", brief: written == nil ? "OPTIONAL" : "WRITTEN HERE") {
            if let s = written { HStack(spacing: 8) { Btn("Copy") { m.copy(s.text, "the summary") }; Btn("Summarize", .primary) { m.summarize() }.disabled(!m.canSummarize) } }
        } content: {
            VStack(alignment: .leading, spacing: 9) {
                switch m.summary {
                case .none:
                    switch m.model {
                    case .none: say("No local model is set up."); Para("The useful lines above still work. For a written summary, choose an MLX model folder in Settings. Portora never downloads one.")
                    case .bad(let why): say("The local model cannot be used."); Para(why + " The useful lines above still work.")
                    case .ready(let x): say(x.name); Para(m.report.lines.isEmpty ? "Ready. Paste a log first." : "Ready. It reads only the useful lines, and nothing leaves this Mac.")
                    }
                case .working: HStack(spacing: 9) { ProgressView().controlSize(.small); say("Reading the useful lines…") }; Para("The first summary takes longest, because the model is loaded from disk.")
                case .failed(let why): say("No summary this time."); ScrollView { Para(why) }
                case .ready(let s):
                    // Above the text and outside the scrolling part, so it always shows.
                    DotLine(.warn, "This can be wrong. Check it against the lines above.")
                    if let f = flags(s) { DotLine(s.leavesOutErrors(of: m.report) ? .bad : .warn, f) }
                    ScrollView {
                        Text(verbatim: s.text).font(.ui(13.6)).foregroundStyle(p.tx).textSelection(.enabled).fixedSize(horizontal: false, vertical: true).frame(maxWidth: .infinity, alignment: .leading).rowEdge(line: 17)
                    }.endsOnWholeRow("summary", over: p.card)
                }
                if written == nil { Spacer(minLength: 0); HStack(spacing: 8) {
                    if m.summary == .working { Btn("Stop") { m.stopSummary() } }
                    else if case .ready = m.model { Btn("Summarize", .primary) { m.summarize() }.disabled(!m.canSummarize) }
                    else { Btn("Open Settings") { m.go(.settings) } }
                } }
            }
        }
    }
    /// What the summary gets wrong, as far as Portora can tell from the log.
    func flags(_ s: LogSummary) -> String? {
        let a = [s.leavesOutErrors(of: m.report) ? "It leaves out \(Text.count(m.report.count(.error), "error"))." : nil, s.strays.isEmpty ? nil : "Not in the log: " + s.strays.prefix(4).joined(separator: ", ")].compactMap { $0 }
        return a.isEmpty ? nil : a.joined(separator: " ")
    }
    func say(_ t: String) -> some View { Text(t).font(.ui(14, .semibold)).foregroundStyle(p.tx).lineLimit(1) }
}
