import XCTest
@testable import PortoraCore

final class TrayTests: XCTestCase {
    let t0 = Date(timeIntervalSince1970: 1_800_000_000)

    func testNewestFirstAndRepeatsMoveUp() {
        var t = Tray(); let a = t.add("one", at: t0); t.add("two", at: t0 + 1)
        XCTAssertEqual(t.clips.map(\.text), ["two", "one"])
        let again = t.add("one", at: t0 + 2)
        XCTAssertEqual(again.id, a.id); XCTAssertEqual(t.clips.map(\.text), ["one", "two"]); XCTAssertEqual(t.clips[0].date, t0 + 2)
    }
    func testSearchNeedsEveryWordAndIgnoresCaseAndAccents() {
        var t = Tray(); t.add("Café menu, blue label", at: t0); t.add("red label", at: t0)
        XCTAssertEqual(t.search("BLUE cafe").count, 1); XCTAssertEqual(t.search("label").count, 2); XCTAssertEqual(t.search("green").count, 0); XCTAssertEqual(t.search("  ").count, 2)
        XCTAssertEqual(t.search("label", .path).count, 0)
    }
    func testRetentionRemovesOldClipsButNotPinnedOnes() {
        for (k, days) in [(Keep.day, 1.0), (.week, 7), (.month, 30)] {
            var t = Tray(); let old = t.add("old", at: t0 - days * 86_400 - 1), pin = t.add("pinned", at: t0 - days * 86_400 - 1); t.add("edge", at: t0 - days * 86_400)
            XCTAssertEqual(t.prune(k, now: t0, pinned: [pin.id]), 1); XCTAssertNil(t[old.id]); XCTAssertEqual(t.clips.count, 2)
        }
        var t = Tray(); t.add("ancient", at: .distantPast); XCTAssertEqual(t.prune(.forever, now: t0, pinned: []), 0)
    }
    func testCountAndSizeLimitsDropTheOldest() {
        var t = Tray(); let first = t.add("n0", at: t0)
        for i in 1...Tray.mostClips { t.add("n\(i)", at: t0 + Double(i)) }
        XCTAssertEqual(t.prune(.forever, now: t0, pinned: []), 1); XCTAssertNil(t[first.id]); XCTAssertEqual(t.clips.count, Tray.mostClips)
        var b = Tray(); for i in 0..<90 { b.add("\(i)" + String(repeating: "x", count: 250_000), at: t0) }
        b.prune(.forever, now: t0, pinned: []); XCTAssertLessThanOrEqual(b.clips.reduce(0) { $0 + $1.text.utf8.count }, Tray.mostBytes)
    }
    func testClearKeepsPinned() { var t = Tray(); let a = t.add("a", at: t0); t.add("b", at: t0); t.clear(keeping: [a.id]); XCTAssertEqual(t.clips, [a]) }
    func testKinds() {
        for (s, k) in [("https://example.com/a", ClipKind.link), (Sample.sumA + "  Sample.dmg", .sum), ("/Volumes/Demo Disk/a.csv", .path), ("[warn] retry 2", .log), ("2026-01-02 10:11:12 started", .log), ("for f in *; do echo $f; done", .block), ("cd /tmp && ls", .block), ("Buy tiles", .text), ("Order for tomorrow: check the drive.", .text), ("", .text)] { XCTAssertEqual(ClipKind.guess(s), k, s) }
    }
    func testPrivateAndSecretCopiesAreSkipped() {
        XCTAssertTrue(CaptureRules.isPrivate(["public.utf8-plain-text", "org.nspasteboard.ConcealedType"])); XCTAssertFalse(CaptureRules.isPrivate(["public.utf8-plain-text"]))
        // Built from pieces so no test file holds anything that looks like a key.
        let dash = "-----"
        for s in [dash + "BEGIN OPENSSH PRIVATE KEY" + dash + "\nAAAA", dash + "BEGIN PRIVATE KEY" + dash, "gh" + "p_" + String(repeating: "a1", count: 18), "AK" + "IA" + "ABCDEFGHIJKLMNOP", "xo" + "xb-" + "123456789012-abc",
                  "h" + "f_" + String(repeating: "aB", count: 17), "export HF_TOKEN=h" + "f_" + String(repeating: "aB", count: 17), "s" + "k-" + String(repeating: "a1", count: 16), "s" + "k-proj-" + String(repeating: "a1_B-", count: 8), "s" + "k-ant-api03-" + String(repeating: "a1_B-", count: 8), "KEY=\"s" + "k-or-v1-" + String(repeating: "0f", count: 32) + "\"", "s" + "k_live_" + String(repeating: "a1", count: 12)] { XCTAssertEqual(CaptureRules.skip(s), .secret, s) }
        XCTAssertNil(CaptureRules.skip("ssh-ed25519 AAAAexample demo public key")); XCTAssertEqual(CaptureRules.skip(" \n "), .empty); XCTAssertEqual(CaptureRules.skip(nil), .empty)
        XCTAssertEqual(CaptureRules.skip(String(repeating: "x", count: CaptureRules.mostBytes + 1)), .large); XCTAssertNil(CaptureRules.skip(String(repeating: "x", count: CaptureRules.mostBytes)))
    }
    func testTextHelpers() {
        XCTAssertEqual(Text.lineCount(""), 0); XCTAssertEqual(Text.lineCount("a"), 1); XCTAssertEqual(Text.lineCount("a\nb"), 2); XCTAssertEqual(Text.lineCount("a\nb\n"), 2)
        XCTAssertEqual(Text.firstLine("\n\n  hello \nx"), "hello"); XCTAssertEqual(Text.count(1, "clip"), "1 clip"); XCTAssertEqual(Text.count(0, "clip"), "0 clips"); XCTAssertEqual(Text.size(1500), "1.5 KB")
    }
}
