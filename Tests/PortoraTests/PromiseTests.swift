// The promises in the README, checked against the source: no commands, no network, no keys.
import XCTest

final class PromiseTests: XCTestCase {
    func testTheSourceNeverRunsConnectsOrLooksAround() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("Sources")
        let files = FileManager.default.enumerator(at: root, includingPropertiesForKeys: nil)!.compactMap { $0 as? URL }.filter { $0.pathExtension == "swift" }
        XCTAssertGreaterThan(files.count, 20)
        let never = ["Process()", "NSTask", "posix_spawn", "popen(", "system(\"", "NSAppleScript", "osascript", "execv", "dlopen", "URLSession", "NWConnection", "NWListener", "CFSocket", "socket(", "HubApi", "HubClient", "import HuggingFace", "Downloader", ".ssh", "homeDirectory", "NSHomeDirectory", "CGEvent", "SecItem"]
        for f in files { let s = try String(contentsOf: f, encoding: .utf8); for n in never { XCTAssertFalse(s.contains(n), "\(f.lastPathComponent) uses \(n)") } }
        // The user's clipboard is reached from one file only.
        for f in files where !["Clipboard.swift", "main.swift"].contains(f.lastPathComponent) { XCTAssertFalse(try String(contentsOf: f, encoding: .utf8).contains("NSPasteboard("), f.lastPathComponent); XCTAssertFalse(try String(contentsOf: f, encoding: .utf8).contains("NSPasteboard.general"), f.lastPathComponent) }
    }
}
