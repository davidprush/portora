import XCTest
@testable import PortoraCore

final class ShelfTests: XCTestCase {
    let now = Date(timeIntervalSince1970: 1_800_000_000)

    func testDefaultShelves() { XCTAssertEqual(ShelfBook().shelves.map(\.name), ["Nuzeva", "OpsDeck", "HiveDeck", "Nestora", "Keynora", "General"]); XCTAssertFalse(ShelfBook().history.canUndo) }
    func testAddAndRenameShelves() throws {
        var b = ShelfBook(); let id = try b.addShelf("  Garden ", at: now); XCTAssertEqual(b.shelf(id)?.name, "Garden")
        XCTAssertThrowsError(try b.addShelf("garden", at: now)) { XCTAssertEqual($0 as? ShelfError, .taken("Garden")) }; XCTAssertThrowsError(try b.addShelf("  ", at: now)) { XCTAssertEqual($0 as? ShelfError, .blank) }
        try b.renameShelf(id, "GARDEN", at: now); XCTAssertEqual(b.shelf(id)?.name, "GARDEN"); XCTAssertThrowsError(try b.renameShelf(id, "General", at: now)); XCTAssertThrowsError(try b.renameShelf(UUID(), "x", at: now))
    }
    func testLastShelfStays() throws {
        var b = ShelfBook(); for s in b.shelves.dropLast() { try b.deleteShelf(s.id, at: now) }
        XCTAssertThrowsError(try b.deleteShelf(b.shelves[0].id, at: now)) { XCTAssertEqual($0 as? ShelfError, .last) }
    }
    func testEveryKindOfChangeUndoesAndRedoesExactly() throws {
        var b = ShelfBook(), states = [b.shelves]
        let clip = Clip(text: "echo hi", date: now), a = b.shelves[0].id, o = b.shelves[1].id, z = b.shelves[5].id
        let item = ShelfItem(title: "Title", body: "Body", note: "Note", added: now)
        func step(_ w: (inout ShelfBook) throws -> Void) throws { try w(&b); XCTAssertNotEqual(b.shelves, states.last); states.append(b.shelves) }
        try step { try $0.add(item, to: a, at: now) }
        try step { try $0.pin(clip, to: z, at: now) }
        try step { try $0.pin(clip, to: a, at: now) }                                   // pinning again moves it
        try step { try $0.update(item.id, title: "New", note: "", body: "Body 2", at: now) }
        try step { try $0.move(item.id, to: z, at: now) }
        try step { _ = try $0.addShelf("Extra", at: now) }
        try step { try $0.renameShelf(a, "Renamed", at: now) }
        try step { try $0.unpin(clip.id, at: now) }
        try step { try $0.deleteShelf(z, at: now) }                                     // takes its items with it
        try step { try $0.deleteShelf(o, at: now) }
        XCTAssertEqual(b.history.all.count, 10)
        for s in states.dropLast().reversed() { XCTAssertNotNil(b.undo()); XCTAssertEqual(b.shelves, s) }
        XCTAssertNil(b.undo())
        for s in states.dropFirst() { XCTAssertNotNil(b.redo()); XCTAssertEqual(b.shelves, s) }
        XCTAssertNil(b.redo()); XCTAssertTrue(b.isSound)
    }
    func testAChangeAfterUndoReplacesTheRedoList() throws {
        var b = ShelfBook(); try b.addShelf("A", at: now); try b.addShelf("B", at: now); b.undo(); try b.addShelf("C", at: now)
        XCTAssertFalse(b.history.canRedo); XCTAssertEqual(b.shelves.suffix(2).map(\.name), ["A", "C"]); XCTAssertEqual(b.history.all.count, 2)
    }
    func testChangesThatChangeNothingAreNotRecorded() throws {
        var b = ShelfBook(); let i = ShelfItem(title: "T", body: "B", added: now); try b.add(i, to: b.shelves[0].id, at: now); let n = b.history.all.count
        try b.update(i.id, title: "T", note: "", body: "B", at: now); try b.move(i.id, to: b.shelves[0].id, at: now); try b.renameShelf(b.shelves[0].id, b.shelves[0].name, at: now)
        XCTAssertEqual(b.history.all.count, n)
    }
    func testPinKeepsItsOwnCopy() throws {
        var b = ShelfBook(), t = Tray(); let c = t.add("keep me\nsecond", at: now); let id = try b.pin(c, to: b.shelves[5].id, at: now); t.delete(c.id)
        XCTAssertEqual(b.item(id)?.body, "keep me\nsecond"); XCTAssertEqual(b.item(id)?.title, "keep me"); XCTAssertEqual(b.pinned, [c.id])
    }
    func testBlankTitlesAreFilled() throws { XCTAssertEqual(ShelfItem(title: " ", body: "\n first\n", added: now).title, "first"); XCTAssertEqual(ShelfItem(title: "", body: "", added: now).title, "Untitled"); XCTAssertEqual(ShelfItem.title(for: Sample.sumA + "  Sample.dmg\n"), "SHA-256 of Sample.dmg"); XCTAssertEqual(ShelfItem.title(for: Sample.sumA), String(Sample.sumA.prefix(60))) }
    func testHistoryIsLimited() throws {
        var b = ShelfBook(); let i = ShelfItem(title: "T", body: "0", added: now); try b.add(i, to: b.shelves[0].id, at: now)
        for n in 1...(ChangeList.most + 20) { try b.update(i.id, title: "T", note: "", body: "\(n)", at: now) }
        XCTAssertEqual(b.history.all.count, ChangeList.most); while b.undo() != nil {}; XCTAssertEqual(b.item(i.id)?.body, "20"); XCTAssertTrue(b.isSound)
    }
    func testBeforeAndAfterTextShowOnlyWhatDiffers() throws {
        var b = ShelfBook(); let s = b.shelves[0].id, i = ShelfItem(title: "Mine", body: "old", added: now)
        try b.add(ShelfItem(title: "Other", body: "untouched", added: now), to: s, at: now); try b.add(i, to: s, at: now); try b.update(i.id, title: "Mine", note: "", body: "new", at: now)
        let c = b.history.all.last!; XCTAssertEqual(c.beforeText, "Shelf: Nuzeva\n\nMine\nold"); XCTAssertEqual(c.afterText, "Shelf: Nuzeva\n\nMine\nnew")
        try b.renameShelf(s, "Zed", at: now); XCTAssertEqual(b.history.all.last!.afterText, "Shelf: Zed")
    }
    func testSampleDataComesAndGoes() {
        var b = ShelfBook(), t = Tray(); Sample.fill(&t, &b, now: now)
        XCTAssertEqual(t.clips.count, 12); XCTAssertEqual(b.itemCount, 8); XCTAssertTrue(b.shelves.allSatisfy { !$0.items.isEmpty }); XCTAssertEqual(t.clips.map(\.date), t.clips.map(\.date).sorted(by: >))
        t.add("mine", at: now); t.removeSamples(); b.removeSamples(at: now); XCTAssertEqual(t.clips.map(\.text), ["mine"]); XCTAssertEqual(b.itemCount, 0); b.undo(); XCTAssertEqual(b.itemCount, 8)
    }
}
