// Small text helpers shared by the features.
import Foundation

public enum Text {
    public static func firstLine(_ s: String, limit: Int = 200) -> String {
        for l in s.prefix(4000).split(whereSeparator: \.isNewline) { let t = l.trimmingCharacters(in: .whitespaces); if !t.isEmpty { return String(t.prefix(limit)) } }
        return ""
    }
    public static func lineCount(_ s: String) -> Int { s.isEmpty ? 0 : s.reduce(1) { $0 + ($1.isNewline ? 1 : 0) } - (s.last!.isNewline ? 1 : 0) }
    public static func size(_ n: Int) -> String { n < 1000 ? count(n, "byte") : n < 1_000_000 ? String(format: "%.1f KB", Double(n) / 1000) : String(format: "%.1f MB", Double(n) / 1_000_000) }
    /// Simple search: every word must appear, in any order, without regard to case or accents.
    public static func matches(_ q: String, _ fields: String...) -> Bool {
        q.split(whereSeparator: \.isWhitespace).allSatisfy { w in fields.contains { $0.range(of: w, options: [.caseInsensitive, .diacriticInsensitive]) != nil } }
    }
    public static func count(_ n: Int, _ one: String) -> String { "\(n) \(one)\(n == 1 ? "" : "s")" }
}

/// A checked regular expression that can be shared between threads.
public struct Pattern: @unchecked Sendable {
    let re: NSRegularExpression
    public init(_ p: String, _ o: NSRegularExpression.Options = []) { re = try! NSRegularExpression(pattern: p, options: o) }
    public func matches(_ s: String) -> Bool { re.firstMatch(in: s, range: NSRange(s.startIndex..., in: s)) != nil }
    public func remove(_ s: String) -> String { re.stringByReplacingMatches(in: s, range: NSRange(s.startIndex..., in: s), withTemplate: "") }
    public func all(_ s: String) -> [String] { re.matches(in: s, range: NSRange(s.startIndex..., in: s)).compactMap { Range($0.range, in: s).map { String(s[$0]) } } }
    static let sum = Pattern(#"(?<![0-9a-fA-F])[0-9a-fA-F]{64}(?![0-9a-fA-F])"#)
}
