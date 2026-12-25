// Ends a scrolling list on a whole row, so no text is cut through where the list stops.
import SwiftUI

struct RowEnd: PreferenceKey {
    struct Edge { let bounds: Anchor<CGRect>, line: CGFloat, pad: CGFloat }
    static var defaultValue: [Edge] { [] }
    static func reduce(value: inout [Edge], nextValue: () -> [Edge]) { value += nextValue() }

    /// How much of the bottom to cover. A row that only partly fits is covered. One too tall for that is shown up to its last whole line.
    static func cover(_ rows: [(top: CGFloat, bottom: CGFloat, line: CGFloat, pad: CGFloat)], height: CGFloat) -> CGFloat {
        guard let r = rows.first(where: { $0.top < height - 0.5 && $0.bottom > height + 0.5 }) else { return 0 }
        if r.bottom - r.top <= height / 2 { return height - max(0, r.top) }
        let text = r.bottom - r.top - 2 * r.pad, pitch = text / max(1, (text / r.line).rounded()), first = r.top + r.pad
        return min(height, max(0, height - max(0, first + ((height - first) / pitch).rounded(.down) * pitch)))
    }
    #if DEBUG
    /// Whole rows shown by each list when it was last drawn, for the window tests.
    nonisolated(unsafe) static var whole: [String: Int] = [:]
    #endif
}
extension View {
    /// `line` is about one line of the row's text, and `pad` the space above and below it.
    func rowEdge(line: CGFloat, pad: CGFloat = 0) -> some View { anchorPreference(key: RowEnd.self, value: .bounds) { [RowEnd.Edge(bounds: $0, line: line, pad: pad)] } }
    /// Goes on the scroll view that holds the rows.
    func endsOnWholeRow(_ name: String, over fill: Color) -> some View {
        overlayPreferenceValue(RowEnd.self) { edges in
            GeometryReader { g in
                let rows = edges.map { e in let f = g[e.bounds]; return (top: f.minY, bottom: f.maxY, line: e.line, pad: e.pad) }, hide = RowEnd.cover(rows, height: g.size.height)
                #if DEBUG
                let _ = RowEnd.whole[name] = rows.filter { $0.top > -0.5 && $0.bottom <= g.size.height - hide + 0.5 }.count
                #endif
                fill.frame(height: hide).frame(maxHeight: .infinity, alignment: .bottom)
            }.allowsHitTesting(false).accessibilityHidden(true)
        }
    }
}
