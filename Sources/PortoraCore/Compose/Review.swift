// Notes about a block, made by reading its text. This is a reading aid and not a guarantee.
import Foundation

public struct Finding: Identifiable, Equatable, Sendable {
    public enum Level: Int, Sendable { case info, look, stop }
    public let level: Level, text: String
    public var id: String { text }
}

public enum Review {
    static let sudo = Pattern(#"(^|[\s;|&(])sudo(\s|$)"#)
    static let remove = Pattern(#"(^|[\s;|&(])rm\s+(-\S+\s+)*(-[A-Za-z]*[rR]|--recursive)|\bdiskutil\s+(erase|partition)|\bmkfs|\bdd\s+if="#)
    static let pipeToShell = Pattern(#"\b(curl|wget)\b.*\|\s*(sudo\s+)?(ba|z)?sh\b"#)
    static let curly = Pattern("[\u{201C}\u{201D}\u{2018}\u{2019}]")
    static let dash = Pattern("(^|\\s)[\u{2013}\u{2014}][A-Za-z]")
    static let comment = Pattern(#"^\s*#(?!!)"#)
    static let blank = Pattern(#"<[a-z][a-z0-9 _-]*>"#)

    static func hidden(_ s: String) -> Bool {
        s.unicodeScalars.contains { u in
            switch u.value { case 0x09, 0x0A: false; case 0...0x1F, 0x7F...0xA0, 0xAD, 0x200B...0x200F, 0x2028...0x202F, 0x2060...0x206F, 0xFEFF: true; default: false }
        }
    }
    public static func read(_ d: Draft) -> [Finding] {
        let text = d.text
        guard !text.isEmpty else { return [] }
        let lines = text.components(separatedBy: "\n")
        var out: [Finding] = []
        func on(_ level: Finding.Level, _ say: String, _ test: (String) -> Bool) {
            let n = lines.indices.filter { test(lines[$0]) }.map { $0 + 1 }
            guard let f = n.first else { return }
            out.append(Finding(level: level, text: (n.count == 1 ? "Line \(f): " : "Lines \(n.prefix(4).map(String.init).joined(separator: ", "))\(n.count > 4 ? "…" : ""): ") + say))
        }
        on(.stop, "deletes or erases. Check the path before you paste.", remove.matches)
        on(.stop, "downloads a script and runs it straight away.", pipeToShell.matches)
        on(.stop, "has characters you cannot see. Retype it.", hidden)
        on(.look, "has curly quotes. A shell does not read them as quotes.", curly.matches)
        on(.look, "has a long dash where an option needs a plain -.", dash.matches)
        on(.look, "uses sudo, so your terminal asks for a password.", sudo.matches)
        on(.look, "has a <placeholder> to fill in.", blank.matches)
        on(.info, "is a comment. A plain zsh prompt can refuse those.", comment.matches)
        if text.hasSuffix("\\") { out.append(Finding(level: .look, text: #"The last line ends with \, so the shell waits for more."#)) }
        if CaptureRules.hasSecret(text) { out.append(Finding(level: .stop, text: "Something here looks like a private key or an access token.")) }
        let asks = d.parts.filter { $0.kind == .ask }.count
        if asks > 0, !d.wrapped { out.append(Finding(level: .stop, text: "Answering no closes the terminal window. Choose IN ( … ).")) }
        else if asks > 0 { out.append(Finding(level: .info, text: "Asks [y/n] \(asks == 1 ? "once" : "\(asks) times"). You answer in your terminal.")) }
        return out.sorted { $0.level.rawValue > $1.level.rawValue }
    }
}
