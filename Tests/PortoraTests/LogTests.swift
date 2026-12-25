import XCTest
@testable import PortoraCore
@testable import PortoraSummary

final class LogTests: XCTestCase {
    func testSampleLog() {
        let r = LogReader.read(Sample.log)
        XCTAssertEqual(r.total, 72); XCTAssertEqual(r.count(.error), 1); XCTAssertEqual(r.count(.warning), 4); XCTAssertEqual(r.lines.filter { $0.kind == .warning }.map(\.times), [2, 1, 1]); XCTAssertEqual(r.count(.result), 2); XCTAssertEqual(r.count(.file), 2)
        XCTAssertEqual(r.lines.first { $0.kind == .error }?.number, 35)
    }
    func testKinds() {
        for (s, k) in [("36 tests passed, 0 failures", LogLine.Kind.result), ("Build finished with no errors", .result), ("0 errors", .result), ("2 errors generated", .error), ("zsh: command not found: x", .error), ("Permission denied", .error), ("warning: x is deprecated", .warning), ("wrote dist/a.dmg", .file), ("exit code 0", .result)] { XCTAssertEqual(LogReader.kind(s), k, s) }
        for s in ["Compiling 48 files", "terrorist-free zone", "", "books are fun"] { XCTAssertNil(LogReader.kind(s), s) }
    }
    func testTerminalCodesAndProgressBars() {
        let e = "\u{1B}"
        let r = LogReader.read("\(e)[1;31merror:\(e)[0m broken\r\n10%\r50%\r100% complete\n\(e)]0;title\u{07}warning: thing\n")
        XCTAssertEqual(r.lines.map(\.text), ["error: broken", "100% complete", "warning: thing"]); XCTAssertEqual(r.total, 3)
    }
    func testEmptyAndRepeats() {
        XCTAssertEqual(LogReader.read("").total, 0); XCTAssertEqual(LogReader.read("\n").lines, [])
        let r = LogReader.read("10:00:01 error: a\n10:00:02 error: a\n10:00:03 error: b"); XCTAssertEqual(r.lines.map(\.times), [2, 1]); XCTAssertEqual(r.text(), "10:00:01 error: a  ×2\n10:00:03 error: b"); XCTAssertEqual(r.text(.warning), "")
    }
    func testExcerptPutsErrorsFirstWithinTheLimit() {
        var l = (0..<400).map { "warning: thing \($0)" }; l.append("error: the last line"); let x = LogReader.read(l.joined(separator: "\n")).excerpt(limit: 500)
        XCTAssertTrue(x.hasSuffix("ERROR: error: the last line")); XCTAssertLessThan(x.count, 520)
        XCTAssertEqual(LogReader.read("[10:00:01] warning: a\n[10:00:02] warning: a").excerpt(), "WARN: warning: a (repeated 2 times)")
    }
    func testALongLogIsQuick() {
        let l = (0..<40_000).map { "[10:00:00] Compiled Lantern\($0).swift" }.joined(separator: "\n"), t = Date(); XCTAssertEqual(LogReader.read(l).total, 40_000); XCTAssertLessThan(Date().timeIntervalSince(t), 15)
    }
    func testNumbersTheModelInventedAreListed() {
        XCTAssertEqual(LogSummary(text: "Built 48 files in 48.2 s with 7 errors and 7 more.", model: "m", seconds: 1, given: "48 files, 48.2 s").strays, ["7"]); XCTAssertEqual(LogSummary(text: "All fine.", model: "m", seconds: 1, given: "").strays, [])
    }
    func testASummaryThatLeavesOutTheErrorIsNoticed() {
        let r = LogReader.read(Sample.log); func s(_ t: String) -> LogSummary { LogSummary(text: t, model: "m", seconds: 1, given: "") }
        XCTAssertTrue(s("The build was fine, with no errors.").leavesOutErrors(of: r)); XCTAssertFalse(s("One error: Lantern was missing.").leavesOutErrors(of: r)); XCTAssertFalse(s("Fine.").leavesOutErrors(of: LogReader.read("done")))
    }
    func testModelTextIsTidied() {
        XCTAssertEqual(MLXSummarizer.tidy(" <think>x</think> Done. "), "Done."); XCTAssertEqual(MLXSummarizer.tidy("<think>never ends"), "")
        XCTAssertEqual(MLXSummarizer.tidy("The build failed because Lantern was missing. It then re"), "The build failed because Lantern was missing.")
    }
    func testModelFolders() throws {
        let d = NSTemporaryDirectory() + "portora-model-" + UUID().uuidString; defer { try? FileManager.default.removeItem(atPath: d) }
        XCTAssertThrowsError(try LocalModel.open(d)) { XCTAssertEqual($0 as? LocalModel.Problem, .missing) }
        try FileManager.default.createDirectory(atPath: d, withIntermediateDirectories: true); XCTAssertThrowsError(try LocalModel.open(d)) { XCTAssertEqual($0 as? LocalModel.Problem, .incomplete("config.json")) }
        for f in ["config.json", "tokenizer.json", "tokenizer_config.json"] { try "{}".write(toFile: d + "/" + f, atomically: true, encoding: .utf8) }
        XCTAssertThrowsError(try LocalModel.open(d)) { XCTAssertEqual($0 as? LocalModel.Problem, .incomplete("a .safetensors file")) }
        try Data(count: 1000).write(to: URL(fileURLWithPath: d + "/model.safetensors")); XCTAssertEqual(try LocalModel.open(d).bytes, 1000); XCTAssertThrowsError(try LocalModel.open(d, memory: 1500)) { XCTAssertEqual($0 as? LocalModel.Problem, .tooBig(1000, 1500)) }
        XCTAssertEqual(LocalModel.name(URL(fileURLWithPath: "/x/models--demo--Tiny-4bit/snapshots/abc")), "Tiny-4bit"); XCTAssertEqual(LocalModel.name(URL(fileURLWithPath: "/x/Tiny")), "Tiny")
    }
    /// Runs only when PORTORA_MODEL names an MLX model folder that is already on the Mac.
    func testRealModelWritesASummary() async throws {
        guard let path = ProcessInfo.processInfo.environment["PORTORA_MODEL"] else { throw XCTSkip("PORTORA_MODEL is not set") }
        let given = LogReader.read(Sample.log).excerpt(), s = try await MLXSummarizer().summarize(given, model: try LocalModel.open(path))
        print("SUMMARY [\(s.model), \(String(format: "%.1f", s.seconds)) s, strays \(s.strays)]: \(s.text)"); XCTAssertGreaterThan(s.text.count, 20)
    }
}
