// The menu bar.
import SwiftUI
import PortoraCore

public struct PortoraCommands: Commands {
    @ObservedObject var m: AppModel
    public init(_ m: AppModel) { self.m = m }
    public var body: some Commands {
        CommandGroup(replacing: .newItem) {
            Button("New Shelf Item") { m.newItem() }.keyboardShortcut("n")
            Button("New Shelf…") { m.askNewShelf() }.keyboardShortcut("n", modifiers: [.command, .shift])
        }
        CommandGroup(replacing: .appSettings) { Button("Settings…") { m.go(.settings) }.keyboardShortcut(",") }
        CommandMenu("Shelves") {
            // ⌘Z stays with the text being typed.
            Button("Undo Shelf Change") { m.undo() }.keyboardShortcut("z", modifiers: [.command, .option]).disabled(!m.book.history.canUndo)
            Button("Redo Shelf Change") { m.redo() }.keyboardShortcut("z", modifiers: [.command, .option, .shift]).disabled(!m.book.history.canRedo)
            Divider()
            Button("Copy Block") { m.copyBlock() }.keyboardShortcut("c", modifiers: [.command, .shift]).disabled(m.draft.text.isEmpty)
            Divider()
            Button(m.settings.capture ? "Turn Capture Off" : "Turn Capture On") { m.setCapture(!m.settings.capture) }
        }
        CommandMenu("Go") {
            ForEach(Array(Tab.allCases.enumerated()), id: \.offset) { i, t in Button(t.rawValue.capitalized) { m.go(t) }.keyboardShortcut(KeyEquivalent(Character("\(i + 1)"))) }
            Divider()
            Button("Search Clips") { m.go(.tray); m.focusSearch += 1 }.keyboardShortcut("f", modifiers: [.command, .shift])
        }
        CommandGroup(replacing: .help) {}
    }
}
