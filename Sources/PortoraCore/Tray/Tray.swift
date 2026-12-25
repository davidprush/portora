// The clipboard history: newest first, limited by age, count and size.
import Foundation

public enum Keep: String, Codable, CaseIterable, Sendable {
    case day, week, month, forever
    public var label: String { switch self { case .day: "1 day"; case .week: "7 days"; case .month: "30 days"; case .forever: "forever" } }
    public var seconds: TimeInterval? { switch self { case .day: 86_400; case .week: 604_800; case .month: 2_592_000; case .forever: nil } }
}

public struct Tray: Codable, Equatable, Sendable {
    public static let mostClips = 500, mostBytes = 20_000_000
    public private(set) var clips: [Clip] = []
    public init() {}

    /// Text that is already in the history moves to the top instead of appearing twice.
    @discardableResult public mutating func add(_ text: String, at now: Date, sample: Bool = false) -> Clip {
        if let i = clips.firstIndex(where: { $0.text == text }) { var c = clips.remove(at: i); c.date = now; c.sample = c.sample && sample; clips.insert(c, at: 0); return c }
        let c = Clip(text: text, date: now, sample: sample)
        clips.insert(c, at: 0); return c
    }
    public mutating func delete(_ id: UUID) { clips.removeAll { $0.id == id } }
    public mutating func clear(keeping pinned: Set<UUID>) { clips.removeAll { !pinned.contains($0.id) } }
    public mutating func removeSamples() { clips.removeAll(where: \.sample) }
    /// Removes clips that are too old, then the oldest ones above the limits. Pinned clips stay.
    @discardableResult public mutating func prune(_ keep: Keep, now: Date, pinned: Set<UUID>) -> Int {
        let before = clips.count
        if let s = keep.seconds { clips.removeAll { !pinned.contains($0.id) && now.timeIntervalSince($0.date) > s } }
        var n = 0, bytes = 0
        clips = clips.filter { c in
            if pinned.contains(c.id) { return true }
            n += 1; bytes += c.text.utf8.count
            return n <= Tray.mostClips && bytes <= Tray.mostBytes
        }
        return before - clips.count
    }
    public func search(_ q: String, _ kind: ClipKind? = nil) -> [Clip] { clips.filter { (kind == nil || $0.kind == kind) && Text.matches(q, $0.text) } }
    public subscript(_ id: UUID?) -> Clip? { clips.first { $0.id == id } }
}
