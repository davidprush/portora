// One copied piece of text, and what kind of text it looks like.
import Foundation

public enum ClipKind: String, Codable, CaseIterable, Sendable {
    case block, sum, path, log, link, text
    public var label: String { switch self { case .block: "BLOCK"; case .sum: "SHA-256"; case .path: "PATH"; case .log: "LOG"; case .link: "LINK"; case .text: "TEXT" } }

    static let commands: Set<String> = ["sudo", "cd", "ls", "for", "if", "while", "brew", "git", "swift", "xcodebuild", "xcrun", "shasum", "sysctl", "echo", "printf", "export", "mkdir", "cp", "mv", "rm", "curl", "ssh", "scp", "rsync", "python3", "pip", "pipx", "npm", "defaults", "hdiutil", "codesign", "zsh", "bash", "sh", "cat", "grep", "tail", "ditto", "chmod", "launchctl"]

    /// A guess from the shape of the text. It only sorts the list; nothing else depends on it.
    public static func guess(_ text: String) -> ClipKind {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines), one = !t.contains("\n")
        if one, t.hasPrefix("https://") || t.hasPrefix("http://"), !t.contains(" ") { return .link }
        if t.utf8.count < 2000, Pattern.sum.matches(t) { return .sum }
        if one, t.hasPrefix("/") || t.hasPrefix("~/"), !t.contains(" -"), !t.contains(" | ") { return .path }
        if LogReader.looksLikeLog(t) { return .log }
        if t.hasPrefix("#!") { return .block }
        let first = t.split(whereSeparator: { " \n\t(;".contains($0) }).first.map(String.init) ?? ""
        return commands.contains(first) || t.contains(" && ") || t.contains("$(") ? .block : .text
    }
}

public struct Clip: Codable, Identifiable, Equatable, Sendable {
    public let id: UUID
    public var text: String, date: Date, kind: ClipKind, sample: Bool
    public init(id: UUID = UUID(), text: String, date: Date, sample: Bool = false) { self.id = id; self.text = text; self.date = date; kind = .guess(text); self.sample = sample }
    /// The first line that says something, for lists.
    public var line: String { Text.firstLine(text) }
}
