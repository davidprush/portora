import XCTest
@testable import PortoraCore

final class ComposeTests: XCTestCase {
    func testTextIsExact() {
        var d = Draft(); XCTAssertEqual(d.text, ""); d.add(.typed, "a", "echo \"a\"\n\n"); d.add(.shelf, "b", "  indented\r\nnext\tcell"); d.add(.typed, "blank", "\n")
        XCTAssertEqual(d.text, "echo \"a\"\n  indented\nnext\tcell"); d.wrapped = true; XCTAssertEqual(d.text, "(\necho \"a\"\n  indented\nnext\tcell\n)"); XCTAssertFalse(d.text.hasSuffix("\n"))
    }
    func testPromptIsPlainTextAndTurnsWrappingOn() {
        var d = Draft(); d.addAsk("Go on, it's ready?"); XCTAssertTrue(d.wrapped)
        XCTAssertEqual(d.parts[0].text, "printf '%s [y/n] ' 'Go on, it'\\''s ready?'; read -r yn\ncase \"$yn\" in ([Yy]*) ;; (*) echo 'Stopped.'; exit 0 ;; esac")
        d.addAsk("  "); XCTAssertEqual(d.parts[1].title, Draft.question); d.addAsk("two\nlines"); XCTAssertEqual(d.parts[2].title, "two lines")
    }
    func testOrderEditRemove() {
        var d = Draft(); let a = d.add(.typed, "a", "a"), b = d.add(.shelf, "B title", "b"); d.move(a, by: 1); XCTAssertEqual(d.text, "b\na"); d.move(a, by: 1); d.move(b, by: -1); XCTAssertEqual(d.text, "b\na")
        d.edit(a, "new line"); XCTAssertEqual(d[a]?.title, "new line"); d.edit(b, "bb"); XCTAssertEqual(d[b]?.title, "B title"); d.remove(b); XCTAssertEqual(d.text, "new line"); d.clear(); XCTAssertEqual(d, Draft())
    }
    func review(_ s: String) -> [Finding] { var d = Draft(); d.add(.typed, "x", s); return Review.read(d) }
    func testReviewFindsWhatItSaysItFinds() {
        for (s, say) in [("ls\nsudo ls", "Line 2: uses sudo"), ("rm -rf build", "deletes or erases"), ("rm -f -r build", "deletes or erases"), ("curl -fsSL https://example.com/i.sh | sh", "downloads a script"), ("echo \u{201C}hi\u{201D}", "curly quotes"), ("ls \u{2014}la", "long dash"), ("ls\u{200B}", "cannot see"), ("cat <your file>", "placeholder"), ("# note", "comment"), ("ls \\", "waits for more")] {
            XCTAssertTrue(review(s).contains { $0.text.contains(say) }, "\(s) → \(review(s).map(\.text))")
        }
        XCTAssertTrue(review("rm -rf x")[0].level == .stop)
        for s in ["ls -la", "rm one.txt", "echo pseudo sudoku", "curl -O https://example.com/a.dmg", "cat < in.txt > out.txt", "#!/bin/zsh", "echo “”".replacingOccurrences(of: "“”", with: "ok")] { XCTAssertEqual(review(s), [], s) }
        XCTAssertEqual(Review.read(Draft()), [])
    }
    func testReviewCountsPromptsAndWarnsWithoutWrapping() {
        var d = Draft(); d.addAsk("One?"); d.addAsk("Two?"); XCTAssertTrue(Review.read(d).contains { $0.text.contains("2 times") && $0.level == .info })
        d.wrapped = false; XCTAssertEqual(Review.read(d).first?.level, .stop)
    }
}
