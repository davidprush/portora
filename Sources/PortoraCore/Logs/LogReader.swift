// Finds the lines of a terminal log that say something. Works without any model.
import Foundation

public struct LogLine: Identifiable, Equatable, Sendable {
    public enum Kind: String, CaseIterable, Sendable { case error, warning, result, file
        public var label: String { switch self { case .error: "ERROR"; case .warning: "WARN"; case .result: "RESULT"; case .file: "FILE" } } }
    public let number: Int, kind: Kind, text: String
    public var times = 1
    public var id: Int { number }
}
public struct LogReport: Equatable, Sendable {
    public var total = 0, lines: [LogLine] = []
    public init() {}
    /// Counts every matching line, including repeats.
    public func count(_ k: LogLine.Kind) -> Int { lines.reduce(0) { $0 + ($1.kind == k ? $1.times : 0) } }
    public func text(_ k: LogLine.Kind? = nil) -> String { lines.filter { k == nil || $0.kind == k }.map { $0.text + ($0.times > 1 ? "  ×\($0.times)" : "") }.joined(separator: "\n") }
    /// The lines a model is given: errors first, then the rest, within a size it can read, in the order of the log. Each line says its kind.
    public func excerpt(limit: Int = 3000) -> String {
        var out: [LogLine] = [], used = 0
        for k in [LogLine.Kind.error, .result, .warning, .file] { for l in lines where l.kind == k { let n = min(l.text.count, 240) + 9; if used + n > limit { break }; used += n; out.append(l) } }
        return out.sorted { $0.number < $1.number }.map { $0.kind.label + ": " + LogReader.stamp.remove(String($0.text.prefix(240))) + ($0.times > 1 ? " (repeated \($0.times) times)" : "") }.joined(separator: "\n")
    }
}

public enum LogReader {
    public static let mostBytes = 5_000_000
    static let escapes = Pattern(#"\x{1B}(\[[0-9;?]*[ -/]*[@-~]|\][^\x{07}\x{1B}]*(\x{07}|\x{1B}\\)|[@-Z\\^_])"#)
    static let stamp = Pattern(#"^\s*[\[(]?(\d{4}-\d\d-\d\d[T ])?\d{1,2}:\d\d(:\d\d)?([.,]\d+)?(Z|[+-]\d{4})?[\])]?\s*"#)
    static let calm = Pattern(#"\b(0|no|zero|without) (errors?|failures?|failed|warnings?|problems?|issues?)\b"#, .caseInsensitive)
    static let error = Pattern(#"\b(errors?|fatal|failed|failures?|fail|panic|exception|traceback|denied|cannot|can't|not found|no such file|segmentation fault|aborted)\b|✘|❌"#, .caseInsensitive)
    static let warning = Pattern(#"\b(warn|warnings?|deprecated|retry|retrying|timed out|timeout|skipped|skipping)\b|⚠"#, .caseInsensitive)
    static let result = Pattern(#"\b(complete|completed|succeeded|success|successfully|passed|finished|done|verified|up to date|exit(ed)? (code|status)|ok)\b|✔|✅"#, .caseInsensitive)
    static let file = Pattern(#"\b(wrote|written to|created|saved|copied|built|installed)\b.*[/.]|(?<![0-9a-f])[0-9a-f]{64}(?![0-9a-f])"#, .caseInsensitive)
    static let opening = Pattern(#"^\s*[\[(]?(\d{4}-\d\d-\d\d[T ]\d|\d{1,2}:\d\d:\d\d|(error|warn|warning|info|debug|fatal|notice)[\]):])"#, .caseInsensitive)

    static func looksLikeLog(_ t: String) -> Bool {
        let l = t.prefix(4000).split(separator: "\n").prefix(20), n = l.filter { opening.matches(String($0)) }.count
        return n > 0 && n * 3 >= l.count
    }
    static func kind(_ s: String) -> LogLine.Kind? {
        let rest = calm.remove(s)
        if error.matches(rest) { return .error }
        if warning.matches(rest) { return .warning }
        if result.matches(rest) || rest.count != s.count { return .result }
        return file.matches(rest) ? .file : nil
    }
    public static func read(_ text: String) -> LogReport {
        var r = LogReport(), seen: [String: Int] = [:]
        guard !text.isEmpty else { return r }
        var all = text.replacingOccurrences(of: "\r\n", with: "\n").components(separatedBy: "\n")
        if all.last == "" { all.removeLast() }
        r.total = all.count
        for (i, raw) in all.enumerated() {
            if i % 512 == 0, Task.isCancelled { break }
            // A progress bar rewrites its line with a carriage return. Only the last state was visible.
            let shown = raw.contains("\r") ? raw.split(separator: "\r").last.map(String.init) ?? "" : raw
            let s = escapes.remove(shown).trimmingCharacters(in: .whitespaces)
            guard !s.isEmpty, let k = kind(s) else { continue }
            let key = stamp.remove(s)
            if let at = seen[key] { r.lines[at].times += 1; continue }
            seen[key] = r.lines.count; r.lines.append(LogLine(number: i + 1, kind: k, text: s))
        }
        return r
    }
}
