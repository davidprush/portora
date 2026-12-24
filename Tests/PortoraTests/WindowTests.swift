// Draws every tab in both themes and several sizes from the made-up sample data. Set PORTORA_RENDERS to keep the pictures.
import XCTest
import SwiftUI
import PortoraSummary
@testable import PortoraCore
@testable import PortoraUI

@MainActor final class WindowTests: ModelCase {
    static let sizes: [(String, CGSize)] = [("standard", CGSize(width: 1400, height: 780)), ("large", CGSize(width: 1920, height: 1080)), ("smallest", CGSize(width: 1200, height: 700))]

    /// A half-used app, as in the prototypes.
    func used() async throws -> AppModel {
        time = Calendar.current.date(bySettingHour: 23, minute: 34, second: 0, of: time)!
        let m = model(); m.addSamples(); m.pin(m.tray.clips[1], to: m.book.shelves[5]); time += 60; m.pin(m.tray.clips[5], to: m.book.shelves[0])
        let s = m.book.shelves[1]; m.select(shelf: s.id, item: s.items[1].id); time += 60; m.edit!.body += "\ndf -h / | tail -1"; m.commitEdit(); try m.book.addShelf("Travel", at: time); m.undo(); m.select(shelf: s.id, item: s.items[1].id); m.open.insert(m.book.shelves[5].id); m.change = m.book.history.all.last { $0.kind == .edit }?.id
        m.addToBlock(m.book.shelves[5].items[0]); m.addAsk(); m.addToBlock(m.book.shelves[1].items[1]); m.typed = "echo \"Finished on $(hostname -s)\""; m.addTyped(); m.part = m.draft.parts[2].id
        m.log = Sample.log; try await until("log") { m.report.total == 72 }; m.said = nil
        return m
    }
    func picture(_ m: AppModel, _ name: String, _ size: CGSize) async throws -> NSBitmapImageRep {
        _ = NSApplication.shared; Flex.tooWide = []
        let v = NSHostingView(rootView: RootView(m, lights: true).frame(width: size.width, height: size.height))
        let win = NSWindow(contentRect: CGRect(origin: CGPoint(x: -9000, y: -9000), size: size), styleMask: [.borderless], backing: .buffered, defer: false)
        win.isReleasedWhenClosed = false; win.contentView = v; v.frame.size = size; v.layoutSubtreeIfNeeded()
        for _ in 0..<4 { try await Task.sleep(for: .milliseconds(30)); v.layoutSubtreeIfNeeded() }
        let k = 1.5, r = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size.width * k), pixelsHigh: Int(size.height * k), bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        r.size = size; v.cacheDisplay(in: v.bounds, to: r); XCTAssertEqual(v.fittingSize, size, "\(name) does not fit the window"); XCTAssertEqual(Flex.tooWide, [], "\(name) has a card that spills over")
        if let out = ProcessInfo.processInfo.environment["PORTORA_RENDERS"] {
            try FileManager.default.createDirectory(atPath: out, withIntermediateDirectories: true)
            try (r.converting(to: .sRGB, renderingIntent: .default) ?? r).representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "\(out)/\(name).png"))
        }
        win.orderOut(nil); win.contentView = nil
        return r
    }
    /// A picture counts only when every side of the window has something drawn on it.
    func check(_ r: NSBitmapImageRep, _ name: String, _ p: Palette) {
        func rgb(_ x: Int, _ y: Int) -> Int { r.colorAt(x: x, y: y).map { Int($0.redComponent * 31) << 10 | Int($0.greenComponent * 31) << 5 | Int($0.blueComponent * 31) } ?? 0 }
        for (i, b) in [(0.0, 0.15, 0.18, 0.95), (0.2, 0.2, 0.6, 0.9), (0.6, 0.2, 1.0, 0.9), (0.0, 0.0, 1.0, 0.12), (0.0, 0.96, 1.0, 1.0)].enumerated() {
            var seen = Set<Int>()
            for y in stride(from: Int(b.1 * Double(r.pixelsHigh)), to: Int(b.3 * Double(r.pixelsHigh)), by: 5) { for x in stride(from: Int(b.0 * Double(r.pixelsWide)), to: Int(b.2 * Double(r.pixelsWide)), by: 5) { seen.insert(rgb(x, y)) } }
            XCTAssertGreaterThan(seen.count, 6, "\(name) region \(i) looks empty")
        }
    }
    func testEveryTabInBothThemesAtEverySize() async throws {
        let m = try await used()
        for (label, size) in Self.sizes { for (t, p) in [("huddy", Palette.huddy), ("slate", .slate)] { m.setTheme(p); for (i, tab) in Tab.allCases.enumerated() { m.tab = tab; let n = "\(label)/\(t)-0\(i + 1)-\(tab.rawValue)"; try FileManager.default.createDirectory(atPath: (ProcessInfo.processInfo.environment["PORTORA_RENDERS"] ?? dir.path) + "/" + label, withIntermediateDirectories: true); check(try await picture(m, n, size), n, p) } } }
    }
    func testFirstOpenAndDialogs() async throws {
        let size = Self.sizes[0].1, m = model(); _ = try await picture(m, "huddy-07-first-open", size); m.addSamples(); m.setTheme(.slate); m.askNewShelf(); _ = try await picture(m, "slate-08-dialog", size)
        m.dialog = nil; m.setTheme(.huddy); m.setCapture(true); m.kind = .path; _ = try await picture(m, "huddy-09-capture-on", size); m.stopCapture(); m.tab = .compose; _ = try await picture(m, "huddy-10-empty-block", size); m.tab = .logs; _ = try await picture(m, "huddy-11-empty-log", size)
    }
    /// Runs only when PORTORA_MODEL names an MLX model folder that is already on the Mac.
    func testARealSummaryInTheWindow() async throws {
        guard let path = ProcessInfo.processInfo.environment["PORTORA_MODEL"] else { throw XCTSkip("PORTORA_MODEL is not set") }
        let m = model(MLXSummarizer()); m.addSamples(); m.setModel(path); m.tab = .logs; m.log = Sample.log; try await until("log") { m.report.total == 72 }; m.summarize(); XCTAssertEqual(m.summary, .working)
        for _ in 0..<600 { if m.summary != .working { break }; try await Task.sleep(for: .milliseconds(100)) }
        guard case .ready(let s) = m.summary else { return XCTFail("no summary: \(m.summary)") }; XCTAssertFalse(s.text.isEmpty)
        for p in [Palette.huddy, .slate] { m.setTheme(p); _ = try await picture(m, "\(p == .huddy ? "huddy" : "slate")-12-real-summary", Self.sizes[0].1); _ = try await picture(m, "\(p == .huddy ? "huddy" : "slate")-13-real-summary-smallest", Self.sizes[2].1) }
    }
    func testUsefulLinesEndOnAWholeRow() async throws {
        let m = model(); m.tab = .logs; m.log = Sample.log; try await until("log") { m.report.total == 72 }
        let s = LogSummary(text: "The build was successful, and the file 'dist/DemoApp.dmg' was written. The 'oldLamp' variable was deprecated, and the 'draft' variable was unused. The build process completed successfully, with 36 tests passing out of 48.", model: "Tiny Demo Model", seconds: 3, given: m.report.excerpt())
        for (label, size) in Self.sizes { for state in [AppModel.SummaryState.none, .ready(s)] {
            m.summary = state; RowEnd.whole = [:]; _ = try await picture(m, "rows-\(label)-\(state == .none ? "before" : "written")", size); print("ROWS \(label) \(state == .none ? "before" : "written") \(RowEnd.whole)")
            XCTAssertGreaterThanOrEqual(RowEnd.whole["useful"] ?? 0, label == "smallest" ? 5 : 8, label); if state != .none { XCTAssertEqual(RowEnd.whole["summary"], 1, "the whole summary should show at \(label)") }
        } }
    }
    func testWhereAListEnds() {
        func c(_ r: [(CGFloat, CGFloat)], _ h: CGFloat) -> CGFloat { RowEnd.cover(r.map { (top: $0.0, bottom: $0.1, line: 15, pad: 7) }, height: h) }
        XCTAssertEqual(c([(0, 29), (29, 58)], 100), 0); XCTAssertEqual(c([(0, 50), (50, 100)], 100), 0)
        XCTAssertEqual(c([(0, 40), (40, 80), (80, 120)], 100), 20); XCTAssertEqual(c([(-20, 20), (20, 60), (60, 101)], 100), 40)
        XCTAssertEqual(c([(0, 314)], 100), 3)   // 20 lines of 15: six whole lines end at 97
    }
    func testVeryLongContentStaysInsideTheWindow() async throws {
        let m = model(); let long = String(repeating: "a very long word ", count: 400); m.setCapture(true); m.stopCapture(); for i in 0..<60 { m.tray.add("\(i) " + long, at: time) }
        _ = try m.book.addShelf(String(repeating: "W", count: 40), at: time); m.select(shelf: m.book.shelves[6].id); for i in 0..<40 { m.newItem(title: "\(i) " + long, body: long) }; for _ in 0..<30 { m.addToBlock(m.tray.clips[0]) }; m.log = (0..<200).map { "error: \($0) " + long.prefix(500) }.joined(separator: "\n"); try await until("log") { m.report.total == 200 }
        for t in Tab.allCases { m.tab = t; let r = try await picture(m, "long-" + t.rawValue, Self.sizes[2].1); check(r, "long " + t.rawValue, .huddy) }
    }
    func testThemesMatchTheSuite() {
        XCTAssertEqual(Palette.huddy.name, "HUDdy"); XCTAssertEqual(Palette.slate.name, "HUDdy Slate"); XCTAssertEqual(Palette.named("unknown"), .huddy)
        XCTAssertEqual(Palette.huddy.ac, Color(.sRGB, red: 0x38 / 255.0, green: 0xbd / 255.0, blue: 0xf8 / 255.0)); XCTAssertEqual(Palette.slate.win, Color(.sRGB, red: 0x0d / 255.0, green: 0x11 / 255.0, blue: 0x17 / 255.0))
    }
}
