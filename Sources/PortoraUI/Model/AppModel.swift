// Everything the window shows. Each feature adds its own actions in an extension beside its tab.
import SwiftUI
import AppKit
import PortoraCore

public enum Tab: String, CaseIterable, Sendable { case tray, shelves, compose, logs, history, settings
    var label: String { rawValue.uppercased() } }

struct Dialog { let title: String, text: String, ok: String; var bad = false, field: String?; var action: ((String) -> String?)? }   // the action returns a reason when it cannot be done

@MainActor public final class AppModel: ObservableObject {
    let store: Store, clipboard: Clipboard, summarizer: (any LogSummarizer)?, now: () -> Date

    @Published public internal(set) var settings: Preferences { didSet { if settings != oldValue { store.save(.settings, settings) } } }
    @Published public internal(set) var tray: Tray { didSet { if tray != oldValue { store.save(.tray, tray) } } }
    @Published public internal(set) var book: ShelfBook { didSet { if book != oldValue { store.save(.shelves, book) } } }
    @Published public internal(set) var draft: Draft { didSet { if draft != oldValue { store.save(.block, draft) } } }

    @Published var tab: Tab = .tray
    @Published var dialog: Dialog?
    @Published var said: String?
    // Tray
    @Published var search = ""
    @Published var kind: ClipKind?
    @Published var clip: UUID?
    @Published var skipped: String?
    @Published var refused = false
    // Shelves
    @Published var filter = ""
    @Published var open: Set<UUID> = []
    @Published var shelf: UUID?
    @Published var item: UUID?
    @Published var edit: ShelfItem?
    // Compose
    @Published var part: UUID?
    @Published var typed = ""
    @Published var question = Draft.question
    // Logs. The pasted log stays in memory and is never saved.
    @Published var log = "" { didSet { if log != oldValue { logChanged() } } }
    @Published var report = LogReport()
    @Published var logKind: LogLine.Kind?
    @Published var summary = SummaryState.none
    enum SummaryState: Equatable { case none, working, ready(LogSummary), failed(String) }
    var reading: Task<Void, Never>?, writing: Task<Void, Never>?
    // History
    @Published var change: UUID?
    // Settings
    @Published var model = ModelState.none
    enum ModelState: Equatable { case none, ready(LocalModel), bad(String) }
    @Published var focusSearch = 0

    private var timer: Timer?, hush: Task<Void, Never>?

    public init(store: Store, clipboard: Clipboard, summarizer: (any LogSummarizer)? = nil, now: @escaping () -> Date = Date.init, tidyEvery: TimeInterval = 60) {
        self.store = store; self.clipboard = clipboard; self.summarizer = summarizer; self.now = now
        settings = store.loadSettings(); tray = store.load(.tray, or: Tray())
        book = store.load(.shelves, or: ShelfBook(), check: \.isSound); draft = store.load(.block, or: Draft())
        prune()
        open = Set(book.shelves.filter { !$0.items.isEmpty }.prefix(3).map(\.id))
        shelf = book.shelves.first { !$0.items.isEmpty }?.id ?? book.shelves[0].id
        checkModel(); refused = clipboard.refused
        if !store.notes.isEmpty { dialog = Dialog(title: "Some saved data could not be read", text: store.notes.joined(separator: "\n\n"), ok: "OK") }
        if settings.capture { startCapture() }
        startTidying(every: tidyEvery)
        appearanceWatch = DistributedNotificationCenter.default().addObserver(forName: Notification.Name("AppleInterfaceThemeChangedNotification"), object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.systemDark = Palette.systemIsDark }
        }
    }

    /// Whether macOS is dark right now. System uses it to pick the new Dark or the new Light look.
    @Published var systemDark = Palette.systemIsDark
    private var appearanceWatch: NSObjectProtocol?
    /// The saved choice: system, dark, light, huddy or huddy-slate.
    var choice: String { settings.choice }
    var palette: Palette { .resolve(choice, systemDark: systemDark) }
    func say(_ s: String) { said = s; hush?.cancel(); hush = Task { try? await Task.sleep(for: .seconds(5)); if !Task.isCancelled { said = nil } } }
    func tell(_ title: String, _ text: String) { dialog = Dialog(title: title, text: text, ok: "OK") }
    func copy(_ s: String, _ what: String) { if clipboard.write(s) { say("Copied \(what)") } else { tell("Nothing was copied", "macOS did not accept the text. Try again.") } }
    func go(_ t: Tab) { commitEdit(); if t == .shelves { settle() }; tab = t }
    /// Saves an unfinished edit and waits for the disk. Called before the app quits.
    public func finish() { commitEdit(); store.flush() }

    // MARK: the clock
    func startCapture() {
        clipboard.ignoreCurrent(); timer?.invalidate()
        let t = Timer(timeInterval: 0.5, repeats: true) { [weak self] _ in MainActor.assumeIsolated { self?.tick() } }
        t.tolerance = 0.1; RunLoop.main.add(t, forMode: .common); timer = t
    }
    func stopCapture() { timer?.invalidate(); timer = nil }
    var isWatching: Bool { timer != nil }
    func tick() { capture() }
    /// Old clips go on time whether capture is on or off, for as long as the app is open.
    private func startTidying(every seconds: TimeInterval) {
        let t = Timer(timeInterval: seconds, repeats: true) { [weak self] t in
            guard let self else { t.invalidate(); return }
            MainActor.assumeIsolated { self.tidy() }
        }
        t.tolerance = seconds / 6; RunLoop.main.add(t, forMode: .common)
    }
    func tidy() { prune(); if settings.capture { refused = clipboard.refused } }
}

/// Short times for lists: today's as a time, older ones as a date.
func clock(_ d: Date, _ now: Date) -> String {
    let f = DateFormatter(); f.locale = Locale(identifier: "en_US_POSIX"); f.dateFormat = Calendar.current.isDate(d, inSameDayAs: now) ? "h:mm a" : "MMM d"; return f.string(from: d)
}
