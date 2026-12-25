// What the Settings tab can do.
import AppKit
import PortoraCore

extension AppModel {
    func setTheme(_ p: Palette) { setTheme(p.id) }
    func setTheme(_ id: String) { settings.theme = id }
    func setKeep(_ k: Keep) {
        if k == settings.keep { return }
        var t = tray; let gone = t.prune(k, now: now(), pinned: book.pinned)
        if gone == 0 { settings.keep = k; return }
        dialog = Dialog(title: "Keep clips for \(k.label)?", text: "\(Text.count(gone, "older clip")) will be removed now. Pinned clips stay.", ok: "Change", bad: true) { [unowned self] _ in settings.keep = k; prune(); return nil }
    }
    func checkModel() {
        guard let f = settings.modelFolder else { model = .none; return }
        do { model = .ready(try LocalModel.open(f)) } catch { model = .bad(error.localizedDescription) }
    }
    func setModel(_ path: String?) { stopSummary(); settings.modelFolder = path; checkModel() }
    func chooseModel() {
        let o = NSOpenPanel(); o.canChooseDirectories = true; o.canChooseFiles = false; o.showsHiddenFiles = true; o.prompt = "Use this model"; o.message = "Choose a folder that holds an MLX model already on this Mac."
        if o.runModal() == .OK, let u = o.url { setModel(u.path) }
    }
    func showData() { store.flush(); try? FileManager.default.createDirectory(at: store.folder, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700]); NSWorkspace.shared.activateFileViewerSelecting([store.folder]) }
    var modelLabel: String { switch model { case .none: "none"; case .ready(let m): m.name; case .bad: "not usable" } }
}
