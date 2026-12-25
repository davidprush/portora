// A paste block being put together. It is only ever text: nothing in Portora runs it.
import Foundation

public struct Part: Codable, Identifiable, Equatable, Sendable {
    public enum Kind: String, Codable, Sendable { case typed, shelf, ask
        public var label: String { switch self { case .typed: "TYPED"; case .shelf: "SHELF"; case .ask: "Y/N" } } }
    public let id: UUID
    public var kind: Kind, title: String, text: String
    public init(id: UUID = UUID(), kind: Kind, title: String, text: String) { self.id = id; self.kind = kind; self.title = title; self.text = text }
}

public struct Draft: Codable, Equatable, Sendable {
    public private(set) var parts: [Part] = []
    /// Puts the block in ( … ), so a “no” ends the block and not the terminal window.
    public var wrapped = false
    public init() {}

    public static let question = "Continue on this Mac?"
    private static func asked(_ q: String) -> String { let t = q.components(separatedBy: .newlines).joined(separator: " ").trimmingCharacters(in: .whitespaces); return t.isEmpty ? question : t }
    /// A [y/n] line for the block. The person pasting it answers in their own terminal.
    public static func ask(_ question: String) -> String {
        let safe = asked(question).replacingOccurrences(of: "'", with: #"'\''"#)
        return "printf '%s [y/n] ' '\(safe)'; read -r yn\ncase \"$yn\" in ([Yy]*) ;; (*) echo 'Stopped.'; exit 0 ;; esac"
    }
    @discardableResult public mutating func add(_ kind: Part.Kind, _ title: String, _ text: String) -> UUID {
        let p = Part(kind: kind, title: title, text: Draft.clean(text)); parts.append(p)
        if kind == .ask { wrapped = true }
        return p.id
    }
    @discardableResult public mutating func addAsk(_ question: String) -> UUID { add(.ask, Draft.asked(question), Draft.ask(question)) }
    public mutating func edit(_ id: UUID, _ text: String) { guard let i = parts.firstIndex(where: { $0.id == id }) else { return }; parts[i].text = text; if parts[i].kind == .typed { parts[i].title = ShelfItem.title(for: text) } }
    public mutating func remove(_ id: UUID) { parts.removeAll { $0.id == id } }
    public mutating func move(_ id: UUID, by n: Int) { guard let i = parts.firstIndex(where: { $0.id == id }), parts.indices.contains(i + n) else { return }; parts.swapAt(i, i + n) }
    public mutating func clear() { self = Draft() }
    public subscript(_ id: UUID?) -> Part? { parts.first { $0.id == id } }

    /// Windows line ends become plain ones and blank lines at the end are dropped. Everything else stays as written.
    static func clean(_ s: String) -> String {
        var t = s.replacingOccurrences(of: "\r\n", with: "\n").replacingOccurrences(of: "\r", with: "\n")
        while t.hasSuffix("\n") { t.removeLast() }
        return t
    }
    /// Exactly what Copy puts on the clipboard. There is no line end after the last line, so pasting does not press Return.
    public var text: String {
        let body = parts.map { Draft.clean($0.text) }.filter { !$0.isEmpty }.joined(separator: "\n")
        return body.isEmpty ? "" : wrapped ? "(\n" + body + "\n)" : body
    }
}
