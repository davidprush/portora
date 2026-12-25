// The only code that touches the clipboard. Reading happens when capture is on, or when the user presses Paste log.
import AppKit
import PortoraCore

@MainActor public final class Clipboard {
    public enum Look: Equatable { case nothing, text(String), skipped(CaptureRules.Skip) }
    private let board: NSPasteboard
    private var seen: Int
    public init(_ board: NSPasteboard = .general) { self.board = board; seen = board.changeCount }

    /// What was copied before capture was turned on is left alone.
    func ignoreCurrent() { seen = board.changeCount }
    /// Reports each new copy once. Private copies are recognised by their type, without reading the text.
    func look() -> Look {
        guard board.changeCount != seen else { return .nothing }
        seen = board.changeCount
        let types = (board.types ?? []).map(\.rawValue)
        if CaptureRules.isPrivate(types) { return .skipped(.hidden) }
        guard types.contains(NSPasteboard.PasteboardType.string.rawValue) else { return .nothing }
        let s = board.string(forType: .string)
        if let why = CaptureRules.skip(s) { return .skipped(why) }
        return .text(s!)
    }
    func read() -> String? { board.string(forType: .string) }
    /// Portora's own copies are not captured again.
    @discardableResult func write(_ s: String) -> Bool { board.clearContents(); let ok = board.setString(s, forType: .string); seen = board.changeCount; return ok }
    /// macOS lets people refuse clipboard access per app. Capture cannot work then, and the window says so.
    var refused: Bool { if #available(macOS 15.4, *) { return board.accessBehavior == .alwaysDeny }; return false }
}
