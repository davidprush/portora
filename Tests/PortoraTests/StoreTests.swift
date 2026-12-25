import XCTest
@testable import PortoraCore

final class StoreTests: XCTestCase {
    var dir = URL(fileURLWithPath: "/")
    override func setUp() { dir = FileManager.default.temporaryDirectory.appendingPathComponent("portora-store-" + UUID().uuidString) }
    override func tearDown() { try? FileManager.default.removeItem(at: dir) }
    func mode(_ u: URL) throws -> Int { (try FileManager.default.attributesOfItem(atPath: u.path)[.posixPermissions] as! NSNumber).intValue }

    func testEverythingComesBackTheSame() throws {
        var b = ShelfBook(), t = Tray(), d = Draft(), p = Preferences(); Sample.fill(&t, &b, now: Date(timeIntervalSince1970: 1_800_000_000)); b.undo(); d.addAsk("OK?"); p.keep = .month; p.theme = "huddy-slate"; p.modelFolder = "/tmp/x"
        let s = Store(folder: dir); s.save(.shelves, b); s.save(.tray, t); s.save(.block, d); s.save(.settings, p); s.flush(); XCTAssertNil(s.problem)
        let r = Store(folder: dir); XCTAssertEqual(r.load(.shelves, or: ShelfBook(), check: \.isSound), b); XCTAssertEqual(r.load(.tray, or: Tray()), t); XCTAssertEqual(r.load(.block, or: Draft()), d); XCTAssertEqual(r.load(.settings, or: Preferences()), p); XCTAssertEqual(r.notes, [])
    }
    func testOnlyThisUserCanReadTheData() throws { let s = Store(folder: dir); s.save(.tray, Tray()); s.flush(); XCTAssertEqual(try mode(dir), 0o700); XCTAssertEqual(try mode(s.url(.tray)), 0o600); s.save(.tray, Tray()); s.flush(); XCTAssertEqual(try mode(s.url(.tray)), 0o600) }
    func testDamagedFilesAreKeptAside() throws {
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true); let s = Store(folder: dir); try "{broken".write(to: s.url(.tray), atomically: true, encoding: .utf8)
        XCTAssertEqual(s.load(.tray, or: Tray()), Tray()); XCTAssertEqual(s.notes.count, 1); s.save(.tray, Tray()); s.flush()
        let f = try FileManager.default.contentsOfDirectory(atPath: dir.path).first { $0.hasPrefix("tray-damaged") }; XCTAssertEqual(try String(contentsOf: dir.appendingPathComponent(try XCTUnwrap(f)), encoding: .utf8), "{broken")
    }
    func testShelvesThatContradictThemselvesAreRefused() throws {
        let s = Store(folder: dir); var b = ShelfBook(); try b.addShelf("X", at: .now); s.save(.shelves, b); s.flush()
        var j = try JSONSerialization.jsonObject(with: Data(contentsOf: s.url(.shelves))) as! [String: Any], h = j["history"] as! [String: Any]; h["done"] = 99; j["history"] = h; try JSONSerialization.data(withJSONObject: j).write(to: s.url(.shelves))
        XCTAssertEqual(s.load(.shelves, or: ShelfBook(), check: \.isSound).shelves.count, 6); XCTAssertEqual(s.notes.count, 1)
    }
    func testAFolderThatCannotBeWrittenIsReported() throws { try "file".write(to: dir, atomically: true, encoding: .utf8); let s = Store(folder: dir.appendingPathComponent("in")); s.save(.tray, Tray()); s.flush(); XCTAssertNotNil(s.problem) }
    func testDefaults() throws {
        XCTAssertFalse(Preferences().capture); XCTAssertEqual(Preferences().keep, .week); XCTAssertEqual(try JSONDecoder().decode(Preferences.self, from: Data("{}".utf8)), Preferences())
        XCTAssertTrue(Store.standard([:]).folder.path.hasSuffix("/Library/Application Support/Portora")); XCTAssertEqual(Store.standard(["PORTORA_STORE": "/tmp/p"]).folder.path, "/tmp/p")
    }
}
