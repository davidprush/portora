// System as the default theme, the one-time move to System, and settings files that cannot be read.
import XCTest
import SwiftUI
@testable import PortoraCore
@testable import PortoraUI

@MainActor final class ThemeTests: ModelCase {
    func write(_ s: String) throws { try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true); try Data(s.utf8).write(to: dir.appendingPathComponent("settings.json")) }
    func saved() throws -> [String: Any] { try JSONSerialization.jsonObject(with: Data(contentsOf: dir.appendingPathComponent("settings.json"))) as! [String: Any] }
    func bytes() throws -> Data { try Data(contentsOf: dir.appendingPathComponent("settings.json")) }

    func testSystemIsTheDefaultAndFollowsMacOS() {
        XCTAssertEqual(Preferences().theme, "system")
        XCTAssertEqual(Palette.resolve("system", systemDark: true), .dark); XCTAssertEqual(Palette.resolve("system", systemDark: false), .light)
        XCTAssertEqual(Palette.resolve("dark", systemDark: false), .dark); XCTAssertEqual(Palette.resolve("light", systemDark: true), .light)
        XCTAssertEqual(Palette.resolve("huddy", systemDark: false), .huddy); XCTAssertEqual(Palette.resolve("huddy-slate", systemDark: true), .slate)
        XCTAssertEqual(Palette.resolve("odd", systemDark: true), .dark)
        let m = model(); XCTAssertEqual(m.choice, "system"); m.systemDark = true; XCTAssertEqual(m.palette, .dark); m.systemDark = false; XCTAssertEqual(m.palette, .light)
        m.setTheme("light"); m.systemDark = true; XCTAssertEqual(m.palette, .light)
        m.setTheme("huddy"); XCTAssertEqual(m.palette, .huddy)
    }
    func testTheNewLooksUseTheApprovedColours() {
        XCTAssertTrue(Palette.dark.mac && Palette.light.mac && !Palette.huddy.mac && !Palette.slate.mac)
        XCTAssertEqual(Palette.dark.win, Color(.sRGB, red: 0x1e / 255.0, green: 0x1e / 255.0, blue: 0x1e / 255.0))
        XCTAssertEqual(Palette.dark.tx, Color(.sRGB, red: 0xf5 / 255.0, green: 0xf5 / 255.0, blue: 0xf7 / 255.0))
        XCTAssertEqual(Palette.dark.ac, Color(.sRGB, red: 0x0a / 255.0, green: 0x84 / 255.0, blue: 0xff / 255.0))
        XCTAssertEqual(Palette.light.win, Color(.sRGB, red: 0xf5 / 255.0, green: 0xf5 / 255.0, blue: 0xf7 / 255.0))
        XCTAssertEqual(Palette.light.tx, Color(.sRGB, red: 0x1d / 255.0, green: 0x1d / 255.0, blue: 0x1f / 255.0))
        XCTAssertEqual(Palette.light.ac, Color(.sRGB, red: 0x00 / 255.0, green: 0x7a / 255.0, blue: 0xff / 255.0))
    }
    func testASavedHuddyOrSlateMovesToSystemOnce() throws {
        for old in ["huddy", "huddy-slate"] {
            try? FileManager.default.removeItem(at: dir)
            try write(#"{"theme":"\#(old)","capture":true,"keep":"month"}"#)
            var m: AppModel? = model(); m!.store.flush()
            XCTAssertEqual(m!.settings.theme, "system", old); XCTAssertTrue(m!.settings.capture); XCTAssertEqual(m!.settings.keep, .month)
            XCTAssertEqual(try saved()["theme"] as? String, "system"); XCTAssertEqual(try saved()["themeSystemMoved"] as? Bool, true)
            m = nil
            // A later choice of HUDdy or HUDdy Slate stays across launches.
            m = model(); m!.setTheme(old == "huddy" ? "huddy-slate" : "huddy"); m!.finish(); m = nil
            m = model(); m!.store.flush(); XCTAssertEqual(m!.settings.theme, old == "huddy" ? "huddy-slate" : "huddy"); m = nil
            m = model(); XCTAssertEqual(m!.choice, old == "huddy" ? "huddy-slate" : "huddy")
        }
    }
    func testSavedDarkLightAndSystemStay() throws {
        for t in ["dark", "light", "system"] {
            try? FileManager.default.removeItem(at: dir)
            try write(#"{"theme":"\#(t)"}"#)
            let m = model(); m.store.flush(); XCTAssertEqual(m.settings.theme, t); XCTAssertEqual(try saved()["theme"] as? String, t)
        }
    }
    func testAMissingSettingsFileStartsWithSystem() throws {
        let m = model(); m.store.flush(); XCTAssertEqual(m.choice, "system")
    }
    func testAnUnreadableSettingsFileIsLeftUnchanged() throws {
        for bad in [#"{ this is not json"#, #"{"theme":"huddy","keep":"week""#, "", #"{"theme": 7}"#] {
            try? FileManager.default.removeItem(at: dir)
            try write(bad); let before = try bytes()
            var m: AppModel? = model()
            XCTAssertTrue(m!.store.settingsUnreadable, bad); XCTAssertEqual(m!.choice, "system")
            m!.setTheme("dark"); m!.setCapture(true); m!.finish(); m = nil
            XCTAssertEqual(try bytes(), before, "changed: \(bad)")
            XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: dir.path).filter { $0.hasPrefix("settings") }, ["settings.json"])
            m = model(); m!.finish(); XCTAssertEqual(try bytes(), before)
        }
    }
    func testAnUnreadableSettingsFileWithoutPermissionIsLeftUnchanged() throws {
        try write(#"{"theme":"huddy"}"#); let before = try bytes(), u = dir.appendingPathComponent("settings.json")
        try FileManager.default.setAttributes([.posixPermissions: 0o000], ofItemAtPath: u.path)
        defer { try? FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: u.path) }
        if (try? Data(contentsOf: u)) != nil { throw XCTSkip("this user can read a file with no permissions") }
        let m = model(); XCTAssertTrue(m.store.settingsUnreadable); m.setTheme("light"); m.finish()
        try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: u.path)
        XCTAssertEqual(try bytes(), before)
    }
}
