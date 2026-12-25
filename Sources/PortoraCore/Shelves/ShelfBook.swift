// The shelves together with their undo history. Every change goes through "edit", so every change can be undone.
import Foundation

public struct ShelfBook: Codable, Equatable, Sendable {
    public private(set) var shelves: [Shelf]
    public private(set) var history = ChangeList()
    public init() { shelves = Shelf.defaults.map { Shelf(name: $0) } }

    // MARK: reading
    public var itemCount: Int { shelves.reduce(0) { $0 + $1.items.count } }
    public var pinned: Set<UUID> { Set(shelves.flatMap(\.items).compactMap(\.clip)) }
    public func shelf(_ id: UUID?) -> Shelf? { shelves.first { $0.id == id } }
    public func item(_ id: UUID?) -> ShelfItem? { shelf(holding: id)?.items.first { $0.id == id } }
    public func shelf(holding item: UUID?) -> Shelf? { shelves.first { $0.items.contains { $0.id == item } } }
    public func pin(of clip: UUID) -> (shelf: Shelf, item: ShelfItem)? { for s in shelves { if let i = s.items.first(where: { $0.clip == clip }) { return (s, i) } }; return nil }

    // MARK: shelves
    private func checked(_ name: String, except: UUID? = nil) throws -> String {
        let n = String(name.trimmingCharacters(in: .whitespacesAndNewlines).prefix(40))
        if n.isEmpty { throw ShelfError.blank }
        if let s = shelves.first(where: { $0.id != except && $0.name.caseInsensitiveCompare(n) == .orderedSame }) { throw ShelfError.taken(s.name) }
        return n
    }
    private func index(_ id: UUID) throws -> Int { guard let i = shelves.firstIndex(where: { $0.id == id }) else { throw ShelfError.missing }; return i }
    private func place(_ id: UUID) throws -> (Int, Int) { for (s, x) in shelves.enumerated() { if let i = x.items.firstIndex(where: { $0.id == id }) { return (s, i) } }; throw ShelfError.missing }

    @discardableResult public mutating func addShelf(_ name: String, at now: Date) throws -> UUID {
        let s = Shelf(name: try checked(name))
        edit(.shelf, "Added shelf “\(s.name)”", now) { $0.append(s) }
        return s.id
    }
    public mutating func renameShelf(_ id: UUID, _ name: String, at now: Date) throws {
        let i = try index(id), n = try checked(name, except: id)
        edit(.shelf, "Renamed shelf “\(shelves[i].name)” to “\(n)”", now) { $0[i].name = n }
    }
    public mutating func deleteShelf(_ id: UUID, at now: Date) throws {
        let i = try index(id)
        if shelves.count == 1 { throw ShelfError.last }
        edit(.delete, "Deleted shelf “\(shelves[i].name)” with \(Text.count(shelves[i].items.count, "item"))", now) { $0.remove(at: i) }
    }

    // MARK: items
    public mutating func add(_ item: ShelfItem, to shelf: UUID, at now: Date) throws {
        let i = try index(shelf)
        edit(.add, "Added “\(item.title)” to \(shelves[i].name)", now) { $0[i].items.append(item) }
    }
    public mutating func update(_ id: UUID, title: String, note: String, body: String, at now: Date) throws {
        let (s, i) = try place(id), t = title.trimmingCharacters(in: .whitespacesAndNewlines), new = t.isEmpty ? ShelfItem.title(for: body) : t
        edit(.edit, "Edited “\(new)”", now) { $0[s].items[i].title = new; $0[s].items[i].note = note; $0[s].items[i].body = body }
    }
    public mutating func move(_ id: UUID, to shelf: UUID, at now: Date) throws {
        let (s, i) = try place(id), to = try index(shelf)
        if s == to { return }
        edit(.move, "Moved “\(shelves[s].items[i].title)” to \(shelves[to].name)", now) { let x = $0[s].items.remove(at: i); $0[to].items.append(x) }
    }
    public mutating func delete(_ id: UUID, at now: Date) throws {
        let (s, i) = try place(id)
        edit(.delete, "Deleted “\(shelves[s].items[i].title)” from \(shelves[s].name)", now) { $0[s].items.remove(at: i) }
    }

    // MARK: pins
    /// Pinning puts a copy of the clip on a shelf. A clip is pinned to one shelf at a time.
    @discardableResult public mutating func pin(_ clip: Clip, to shelf: UUID, at now: Date) throws -> UUID {
        let to = try index(shelf)
        if let old = pin(of: clip.id) { try move(old.item.id, to: shelf, at: now); return old.item.id }
        let item = ShelfItem(title: "", body: clip.text, added: now, clip: clip.id, sample: clip.sample)
        edit(.pin, "Pinned “\(item.title)” to \(shelves[to].name)", now) { $0[to].items.append(item) }
        return item.id
    }
    public mutating func unpin(_ clip: UUID, at now: Date) throws {
        guard let old = pin(of: clip) else { throw ShelfError.missing }
        let (s, i) = try place(old.item.id)
        edit(.pin, "Unpinned “\(old.item.title)” from \(old.shelf.name)", now) { $0[s].items.remove(at: i) }
    }

    // MARK: samples
    public mutating func addSamples(_ items: [(shelf: String, item: ShelfItem)], at now: Date) {
        edit(.add, "Added the sample items", now) { s in for (n, x) in items { let i = s.firstIndex { $0.name == n } ?? s.count - 1; s[i].items.append(x) } }
    }
    public var hasSamples: Bool { shelves.contains { $0.items.contains(where: \.sample) } }
    public mutating func removeSamples(at now: Date) { edit(.delete, "Removed the sample items", now) { s in for i in s.indices { s[i].items.removeAll(where: \.sample) } } }

    // MARK: history
    private mutating func edit(_ kind: Change.Kind, _ label: String, _ now: Date, _ work: (inout [Shelf]) -> Void) {
        var next = shelves; work(&next)
        guard next != shelves else { return }
        history.record(Change(kind: kind, label: label, date: now, from: shelves, to: next)); shelves = next
    }
    @discardableResult public mutating func undo() -> Change? { guard let c = history.stepBack() else { return nil }; shelves = c.reversed(shelves); return c }
    @discardableResult public mutating func redo() -> Change? { guard let c = history.stepForward() else { return nil }; shelves = c.applied(shelves); return c }
    public mutating func clearHistory() { history = ChangeList() }

    /// Saved data that contradicts itself is refused rather than half used.
    public var isSound: Bool {
        let ids = shelves.map(\.id), items = shelves.flatMap { $0.items.map(\.id) }
        return !shelves.isEmpty && Set(ids).count == ids.count && Set(items).count == items.count && history.isSound
    }
}
