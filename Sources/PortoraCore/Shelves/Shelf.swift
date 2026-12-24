// Shelves and the items on them.
import Foundation

public struct ShelfItem: Codable, Identifiable, Equatable, Sendable {
    public let id: UUID
    public var title: String, body: String, note: String, added: Date
    /// The clip this item was pinned from, if any. The item keeps its own copy of the text.
    public var clip: UUID?
    public var sample: Bool
    public init(id: UUID = UUID(), title: String, body: String, note: String = "", added: Date, clip: UUID? = nil, sample: Bool = false) {
        let t = title.trimmingCharacters(in: .whitespacesAndNewlines)
        self.id = id; self.title = t.isEmpty ? ShelfItem.title(for: body) : t; self.body = body; self.note = note; self.added = added; self.clip = clip; self.sample = sample
    }
    /// A checksum line is named after its file, because the digits say nothing in a list.
    public static func title(for body: String) -> String {
        let one = body.trimmingCharacters(in: .whitespacesAndNewlines)
        if !one.contains("\n"), Pattern.sum.matches(one), let f = one.split(whereSeparator: \.isWhitespace).last(where: { $0.count != 64 }) { return "SHA-256 of " + f.prefix(48) }
        let l = Text.firstLine(body, limit: 60); return l.isEmpty ? "Untitled" : l
    }
}

public struct Shelf: Codable, Identifiable, Equatable, Sendable {
    public let id: UUID
    public var name: String, items: [ShelfItem]
    public init(id: UUID = UUID(), name: String, items: [ShelfItem] = []) { self.id = id; self.name = name; self.items = items }
    public static let defaults = ["Nuzeva", "OpsDeck", "HiveDeck", "Nestora", "Keynora", "General"]
}

public enum ShelfError: LocalizedError, Equatable {
    case blank, taken(String), last, missing
    public var errorDescription: String? {
        switch self {
        case .blank: "Give the shelf a name."
        case .taken(let n): "There is already a shelf named “\(n)”."
        case .last: "Keep at least one shelf, so pinned items have a place to go."
        case .missing: "That shelf or item is no longer here."
        }
    }
}
