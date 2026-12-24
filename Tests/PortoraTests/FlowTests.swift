// Uses the window's own model with a scratch folder and a private clipboard. The Mac's real clipboard is never touched.
import XCTest
import AppKit
@testable import PortoraCore
@testable import PortoraUI

struct FakeWriter: LogSummarizer {
    var fail = false
    func summarize(_ excerpt: String, model: LocalModel) async throws -> LogSummary { if fail { throw LocalModel.Problem.missing }; return LogSummary(text: "Saw: " + excerpt.prefix(20), model: model.name, seconds: 0.1, given: excerpt) }
}
@MainActor class ModelCase: XCTestCase {
    var dir = URL(fileURLWithPath: "/"), board = NSPasteboard(name: .init("x")), time = Date(timeIntervalSince1970: 1_800_000_000)
    override func setUp() async throws { dir = FileManager.default.temporaryDirectory.appendingPathComponent("portora-flow-" + UUID().uuidString); board = NSPasteboard(name: .init("portora-test-" + UUID().uuidString)); board.clearContents() }
    override func tearDown() async throws { board.releaseGlobally(); try? FileManager.default.removeItem(at: dir) }
    func model(_ w: (any LogSummarizer)? = nil) -> AppModel { AppModel(store: Store(folder: dir), clipboard: Clipboard(board), summarizer: w, now: { [unowned self] in time }) }
    func other(copies s: String, _ extra: String? = nil) { board.clearContents(); board.setString(s, forType: .string); if let e = extra { board.setString("", forType: .init(e)) } }
    func until(_ what: String, _ t: @escaping @MainActor () -> Bool) async throws { for _ in 0..<300 { if t() { return }; try await Task.sleep(for: .milliseconds(20)) }; XCTFail("Timed out: " + what) }
    func modelFolder() throws -> String {
        let d = dir.appendingPathComponent("Tiny Demo Model"); try FileManager.default.createDirectory(at: d, withIntermediateDirectories: true)
        for f in ["config.json", "tokenizer.json", "tokenizer_config.json", "model.safetensors"] { try "{}".write(to: d.appendingPathComponent(f), atomically: true, encoding: .utf8) }
        return d.path
    }
}
@MainActor final class FlowTests: ModelCase {
    func testNothingIsReadUntilCaptureIsOn() {
        let m = model(); XCTAssertFalse(m.settings.capture); XCTAssertFalse(m.isWatching); other(copies: "early"); m.tick(); XCTAssertEqual(m.tray.clips, [])
        m.setCapture(true); XCTAssertTrue(m.isWatching); m.tick(); XCTAssertEqual(m.tray.clips, [], "text copied before capture was on must be left alone")
        other(copies: "first"); m.tick(); m.tick(); XCTAssertEqual(m.tray.clips.map(\.text), ["first"])
        m.setCapture(false); XCTAssertFalse(m.isWatching); other(copies: "late"); m.tick(); XCTAssertEqual(m.tray.clips.count, 1)
    }
    func testOldClipsGoWhileCaptureIsOffAndTheAppStaysOpen() async throws {
        let m = AppModel(store: Store(folder: dir), clipboard: Clipboard(board), now: { [unowned self] in time }, tidyEvery: 0.05)
        m.tray.add("old", at: time); m.tray.add("pinned", at: time); m.pin(m.tray.clips.first { $0.text == "pinned" }!, to: m.book.shelves[0]); XCTAssertFalse(m.settings.capture); XCTAssertFalse(m.isWatching)
        time += 6 * 86_400; m.tray.add("new", at: time); other(copies: "not mine"); try await Task.sleep(for: .milliseconds(200)); XCTAssertEqual(m.tray.clips.count, 3)
        time += 2 * 86_400; try await until("retention") { m.tray.clips.count == 2 }
        XCTAssertEqual(Set(m.tray.clips.map(\.text)), ["new", "pinned"]); m.finish(); XCTAssertEqual(Set(Store(folder: dir).load(.tray, or: Tray()).clips.map(\.text)), ["new", "pinned"], "the file must lose the old clip too")
    }
    func testTheTimerItselfCaptures() async throws { let m = model(); m.setCapture(true); other(copies: "timed"); try await until("capture") { m.tray.clips.count == 1 }; m.setCapture(false) }
    func testPrivateCopiesAreSkippedAndExplained() {
        let m = model(); m.setCapture(true); other(copies: "hunter", "org.nspasteboard.ConcealedType"); m.tick(); XCTAssertEqual(m.tray.clips, []); XCTAssertNotNil(m.skipped); XCTAssertFalse(m.skipped!.contains("hunter"))
        other(copies: "-----BEGIN " + "PRIVATE KEY-----"); m.tick(); XCTAssertEqual(m.tray.clips, []); m.stopCapture()
    }
    func testCopyBackIsNotCapturedAgain() {
        let m = model(); m.setCapture(true); other(copies: "a"); m.tick(); other(copies: "b"); m.tick(); m.copyClip(m.tray.clips[1]); m.tick()
        XCTAssertEqual(board.string(forType: .string), "a"); XCTAssertEqual(m.tray.clips.map(\.text), ["b", "a"]); m.stopCapture()
    }
    func testCaptureChoiceAndDataSurviveARestart() {
        let m = model(); m.addSamples(); m.setCapture(true); m.setTheme(.slate); m.finish(); m.stopCapture()
        let n = model(); XCTAssertTrue(n.settings.capture); XCTAssertTrue(n.isWatching); XCTAssertEqual(n.tray, m.tray); XCTAssertEqual(n.book, m.book); XCTAssertEqual(n.palette, .slate); n.stopCapture()
    }
    func testSearchPinDeleteAndUndo() {
        let m = model(); m.addSamples(); m.search = "kiln"; let c = m.currentClip!; XCTAssertEqual(m.shownClips.count, 1); let g = m.book.shelves[5]
        m.pin(c, to: g); XCTAssertEqual(m.book.pinned, [c.id]); m.deleteClip(c); XCTAssertNil(m.tray[c.id]); XCTAssertEqual(m.book.itemCount, 9)
        m.undo(); XCTAssertEqual(m.book.itemCount, 8); m.redo(); XCTAssertEqual(m.book.itemCount, 9)
    }
    func testClearAsksFirstAndKeepsPinned() { let m = model(); m.addSamples(); let c = m.tray.clips[3]; m.pin(c, to: m.book.shelves[0]); m.askClear(); XCTAssertEqual(m.tray.clips.count, 12); XCTAssertNil(m.dialog!.action!("")); XCTAssertEqual(m.tray.clips, [c]) }
    func testShorterRetentionAsksBeforeRemoving() {
        let m = model(); m.addSamples(); time += 3 * 86_400; m.setKeep(.month); XCTAssertNil(m.dialog); m.setKeep(.day); XCTAssertNotNil(m.dialog); XCTAssertEqual(m.settings.keep, .month); XCTAssertEqual(m.tray.clips.count, 12)
        _ = m.dialog!.action!(""); XCTAssertEqual(m.settings.keep, .day); XCTAssertEqual(m.tray.clips, [])
    }
    func testEditsAreSavedWhenMovingOnAndCanBeUndone() {
        let m = model(); m.addSamples(); let s = m.book.shelves[1]; m.select(shelf: s.id, item: s.items[1].id); m.edit!.body = "changed"; XCTAssertTrue(m.isEdited); m.go(.tray); XCTAssertEqual(m.book.item(s.items[1].id)?.body, "changed")
        m.undo(); XCTAssertEqual(m.book.item(s.items[1].id), s.items[1]); XCTAssertFalse(m.isEdited); m.edit!.title = "  "; m.finish(); XCTAssertEqual(m.book.item(s.items[1].id)?.title, "sysctl vm.swapusage")
    }
    func testShelfDialogs() {
        let m = model(); m.askNewShelf(); XCTAssertNotNil(m.dialog!.action!("general")); XCTAssertEqual(m.book.shelves.count, 6); XCTAssertNil(m.dialog!.action!("Garden")); XCTAssertEqual(m.currentShelf.name, "Garden")
        m.askRename(); XCTAssertNil(m.dialog!.action!("Yard")); XCTAssertEqual(m.currentShelf.name, "Yard"); m.newItem(title: "x", body: "y"); m.askDeleteShelf(); XCTAssertNil(m.dialog!.action!("")); XCTAssertEqual(m.book.shelves.count, 6); m.undo(); XCTAssertEqual(m.book.shelves.last?.items.count, 1)
    }
    func testMovingAndDeletingAnItem() { let m = model(); m.addSamples(); let i = m.item!; m.moveItem(to: m.book.shelves[4]); XCTAssertEqual(m.currentShelf.name, "Keynora"); XCTAssertEqual(m.item, i); m.deleteItem(); XCTAssertNil(m.book.item(i)); m.undo(); m.undo(); XCTAssertEqual(m.book.shelf(holding: i)?.name, "Nuzeva") }
    func testComposeCopiesExactlyThePreview() {
        let m = model(); m.addSamples(); m.typed = "echo start"; m.addTyped(); m.addTyped(); m.question = "Ready?"; m.addAsk(); m.addToBlock(m.book.shelves[5].items[0]); XCTAssertEqual(m.draft.parts.count, 3); XCTAssertEqual(m.typed, "")
        m.copyBlock(); XCTAssertEqual(board.string(forType: .string), m.draft.text); XCTAssertTrue(m.draft.text.hasPrefix("(\necho start\nprintf")); m.finish(); XCTAssertEqual(model().draft, m.draft)
        m.addToBlock(m.tray.clips[0]); m.removePart(m.draft.parts[0]); XCTAssertEqual(m.draft.parts.count, 3)
    }
    func testLogsWorkWithoutAModel() async throws {
        let m = model(FakeWriter()); other(copies: Sample.log); m.pasteLog(); try await until("log") { m.report.total == 72 }; XCTAssertEqual(m.model, .none); XCTAssertFalse(m.canSummarize); m.summarize(); XCTAssertEqual(m.summary, .none)
        m.logKind = .error; m.copyLines(); XCTAssertEqual(board.string(forType: .string), "[23:01:44] error: cannot find 'Lantern' in scope"); m.pinLines(to: m.book.shelves[1]); XCTAssertEqual(m.book.itemCount, 1)
        m.finish(); for f in try FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil) { XCTAssertFalse(try String(contentsOf: f, encoding: .utf8).contains("Compiled Lantern"), "the pasted log must not be saved") }
    }
    func testSummaryWithAModelAndItsFailure() async throws {
        let f = try modelFolder(); let m = model(FakeWriter()); m.setModel(f); XCTAssertEqual(m.modelLabel, "Tiny Demo Model"); m.log = Sample.log; try await until("log") { m.report.total == 72 }; m.summarize(); try await until("summary") { if case .ready = m.summary { return true }; return false }
        m.log = "new"; XCTAssertEqual(m.summary, .none)
        let n = model(FakeWriter(fail: true)); n.setModel(f); n.log = Sample.log; try await until("log") { n.report.total == 72 }; n.summarize(); try await until("failure") { if case .failed = n.summary { return true }; return false }
        try FileManager.default.removeItem(atPath: f); n.checkModel(); guard case .bad = n.model else { return XCTFail("a missing model must be reported") }; XCTAssertFalse(n.canSummarize)
    }
    func testDroppedFiles() throws {
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true); let m = model()
        func file(_ n: String, _ d: Data) throws -> URL { let u = dir.appendingPathComponent(n); try d.write(to: u); return u }
        XCTAssertTrue(m.drop([try file("notes.txt", Data("hello".utf8))])); XCTAssertEqual(m.edit?.title, "notes.txt"); XCTAssertEqual(m.edit?.body, "hello")
        m.dialog = nil; _ = m.drop([try file("key", Data(("-----BEGIN " + "RSA PRIVATE KEY-----").utf8))]); XCTAssertNotNil(m.dialog); m.dialog = nil; _ = m.drop([try file("bin", Data([0, 159, 255]))]); XCTAssertNotNil(m.dialog)
        m.dialog = nil; _ = m.drop([try file("big", Data(repeating: 65, count: CaptureRules.mostBytes + 1))]); XCTAssertNotNil(m.dialog); XCTAssertEqual(m.book.itemCount, 1)
        m.tab = .logs; _ = m.drop([try file("a.log", Data("error: x".utf8))]); XCTAssertEqual(m.log, "error: x"); m.dialog = nil; _ = m.drop([dir]); XCTAssertNotNil(m.dialog); m.tab = .settings; _ = m.drop([URL(fileURLWithPath: try modelFolder(), isDirectory: true)]); XCTAssertEqual(m.modelLabel, "Tiny Demo Model")
    }
    func testDamagedDataIsExplained() throws { try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true); try "nope".write(to: dir.appendingPathComponent("shelves.json"), atomically: true, encoding: .utf8); let m = model(); XCTAssertNotNil(m.dialog); XCTAssertEqual(m.book.shelves.count, 6) }
}
