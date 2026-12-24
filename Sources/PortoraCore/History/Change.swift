// One undoable change, and the list of them. A change holds only the shelves it touched, before and after.
import Foundation

public struct Change: Codable, Identifiable, Equatable, Sendable {
    public enum Kind: String, Codable, Sendable { case add, edit, move, delete, pin, shelf
        public var label: String { rawValue.uppercased() } }
    public let id: UUID, kind: Kind, label: String, date: Date
    public let before: [Shelf], after: [Shelf]
    let orderBefore: [UUID], orderAfter: [UUID]

    init(kind: Kind, label: String, date: Date, from a: [Shelf], to b: [Shelf]) {
        id = UUID(); self.kind = kind; self.label = label; self.date = date
        before = a.filter { !b.contains($0) }; after = b.filter { !a.contains($0) }
        orderBefore = a.map(\.id); orderAfter = b.map(\.id)
    }
    func reversed(_ s: [Shelf]) -> [Shelf] { Change.put(before, orderBefore, on: s) }
    func applied(_ s: [Shelf]) -> [Shelf] { Change.put(after, orderAfter, on: s) }
    private static func put(_ changed: [Shelf], _ order: [UUID], on s: [Shelf]) -> [Shelf] { order.compactMap { id in changed.first { $0.id == id } ?? s.first { $0.id == id } } }
    var bytes: Int { (before + after).reduce(0) { $0 + $1.items.reduce(0) { $0 + $1.body.utf8.count + $1.note.utf8.count + 100 } } }

    /// The part worth showing: the shelves and items that differ, as text.
    public var beforeText: String { Change.show(before, without: after) }
    public var afterText: String { Change.show(after, without: before) }
    private static func show(_ a: [Shelf], without b: [Shelf]) -> String {
        a.compactMap { s -> String? in
            let same = b.first { $0.id == s.id }, diff = s.items.filter { !(same?.items.contains($0) ?? false) }
            if diff.isEmpty, let o = same, o.name == s.name { return nil }
            return (["Shelf: " + s.name] + diff.map { i in "\n" + i.title + (i.note.isEmpty ? "" : "\nNote: " + i.note) + "\n" + i.body }).joined(separator: "\n")
        }.joined(separator: "\n\n")
    }
}

public struct ChangeList: Codable, Equatable, Sendable {
    public static let most = 200, mostBytes = 20_000_000
    /// Oldest first. Those at "done" and beyond are undone and can be redone.
    public private(set) var all: [Change] = []
    public private(set) var done = 0
    public init() {}
    public var canUndo: Bool { done > 0 }
    public var canRedo: Bool { done < all.count }
    public var undone: Int { all.count - done }
    public func isUndone(_ c: Change) -> Bool { all.firstIndex { $0.id == c.id }.map { $0 >= done } ?? false }
    /// A new change after an undo replaces the changes that were undone.
    mutating func record(_ c: Change) {
        all.removeSubrange(done...); all.append(c)
        var bytes = all.reduce(0) { $0 + $1.bytes }
        while all.count > 1, all.count > ChangeList.most || bytes > ChangeList.mostBytes { bytes -= all.removeFirst().bytes }
        done = all.count
    }
    mutating func stepBack() -> Change? { guard canUndo else { return nil }; done -= 1; return all[done] }
    mutating func stepForward() -> Change? { guard canRedo else { return nil }; done += 1; return all[done - 1] }
    var isSound: Bool { (0...all.count).contains(done) }
}
