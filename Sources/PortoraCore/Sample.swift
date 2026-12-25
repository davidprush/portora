// Made-up data for trying the app. No real name, machine, file or checksum.
import Foundation

public enum Sample {
    static let sumA = "9f2c41d07be8a35d1c60f4b7e2a98d3355c1700e6b4fd8129a7be03c5d61f284", sumB = "41ab77c09d5e02f3c8861e9a07db54f6312cb8ed90a7451ff6207b3ec49d185a"
    static let clips: [(Double, String)] = [
        (2, "for f in *.dmg; do\n  shasum -a 256 \"$f\"\ndone"),
        (4, sumA + "  Sample.dmg"),
        (13, "/Volumes/Demo Disk/Exports/report-04.csv"),
        (30, "[warn] retry 2 of 5: demo-loft did not answer"),
        (36, "https://example.com/docs/handoff"),
        (53, "Decision: keep the blue label on the spare drive, and the green one on the travel drive."),
        (82, sumB + "  Demo-2.dmg"),
        (99, "brew list --versions | sort"),
        (134, "Call the kiln shop about the sample tiles"),
        (170, "/Volumes/Demo Disk/Notes/harbour-log.md"),
        (205, "[error] demo-dock: volume is full, 0 of 48 files copied"),
        (260, "Order for tomorrow: check the spare drive, then the garden notes, then the tile samples."),
    ]
    static let items: [(String, String, String, String)] = [
        ("Nuzeva", "Reindex the sample feed", "Refresh the sample feed first, then rebuild its index. Allow about two minutes.", ""),
        ("Nuzeva", "Digest wording, second draft", "Five stories, one line each. Put the harbour story last.", "Made-up wording for the demo."),
        ("OpsDeck", "Pairing steps for a spare Mac", "1. Open the app on both Macs.\n2. Read the six digits aloud.\n3. Approve on the second Mac.", ""),
        ("OpsDeck", "Swap check before a build", "sysctl vm.swapusage\nmemory_pressure | tail -1", "Run it before and after, then compare the two lines."),
        ("HiveDeck", "Bench settings", "Three prompts, 256 tokens each, warm start.", ""),
        ("Nestora", "Folder names we chose", "Harbour, Kiln, Garden, Letters", ""),
        ("Keynora", "Demo host label", "demo-cabin is the made-up Mac used in the pictures.", ""),
        ("General", "Any-Mac header", "echo \"This Mac: $(hostname -s)\"\nsw_vers -productVersion", "First part of every block."),
    ]
    public static let log: String = {
        var l = ["[23:01:02] Building DemoApp", "[23:01:09] Compiling 48 files"]
        for i in 0..<30 { l.append(String(format: "[23:01:%02d] Compiled Lantern%02d.swift", 10 + i, i)) }
        l += ["[23:01:41] warning: unused value 'draft'", "[23:01:42] warning: unused value 'draft'", "[23:01:44] error: cannot find 'Lantern' in scope", "[23:01:44] retry 1 of 3", "[23:02:10] Compiling 48 files"]
        for i in 0..<30 { l.append(String(format: "[23:02:%02d] Compiled Lantern%02d.swift", 11 + i, i)) }
        l += ["[23:02:52] warning: 'oldLamp' is deprecated", "[23:02:58] Build complete (48.2 s)", "[23:03:00] 36 tests passed, 0 failures", "[23:03:01] wrote dist/DemoApp.dmg", sumA + "  dist/DemoApp.dmg"]
        return l.joined(separator: "\n")
    }()

    public static func fill(_ tray: inout Tray, _ book: inout ShelfBook, now: Date) {
        for (min, t) in clips.reversed() { tray.add(t, at: now.addingTimeInterval(-min * 60), sample: true) }
        book.addSamples(items.map { ($0.0, ShelfItem(title: $0.1, body: $0.2, note: $0.3, added: now.addingTimeInterval(-7200), sample: true)) }, at: now)
    }
}
