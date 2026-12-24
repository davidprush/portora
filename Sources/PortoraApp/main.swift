// Starts Portora: one window, one set of saved data.
import SwiftUI
import AppKit
import PortoraCore
import PortoraUI
import PortoraSummary

final class Delegate: NSObject, NSApplicationDelegate {
    @MainActor static var model: AppModel?
    func applicationDidFinishLaunching(_ n: Notification) { NSApp.setActivationPolicy(.regular); NSApp.activate() }
    /// With capture on, closing the window leaves Portora in the Dock so copies are still kept.
    @MainActor func applicationShouldTerminateAfterLastWindowClosed(_ a: NSApplication) -> Bool { !(Delegate.model?.settings.capture ?? false) }
    @MainActor func applicationWillTerminate(_ n: Notification) { Delegate.model?.finish() }
}
struct PortoraApp: App {
    @NSApplicationDelegateAdaptor(Delegate.self) private var delegate
    @StateObject private var model: AppModel
    init() {
        // Quotes and dashes must reach a shell exactly as typed, whatever the Mac's keyboard settings say.
        for k in ["NSAutomaticQuoteSubstitutionEnabled", "NSAutomaticDashSubstitutionEnabled", "NSAutomaticTextReplacementEnabled", "NSAutomaticSpellingCorrectionEnabled", "NSAutomaticCapitalizationEnabled", "NSAutomaticPeriodSubstitutionEnabled"] { UserDefaults.standard.set(false, forKey: k) }
        let env = ProcessInfo.processInfo.environment
        // Checks use a clipboard of their own, so they never see the user's.
        let board = env["PORTORA_PASTEBOARD"].map { NSPasteboard(name: .init($0)) } ?? .general
        let m = AppModel(store: .standard(env), clipboard: Clipboard(board), summarizer: MLXSummarizer())
        // The launch check can ask for one summary of the made-up log, to prove the packaged app finds its shaders. The result goes into the scratch store.
        if let folder = env["PORTORA_CHECK_MODEL"], let out = env["PORTORA_STORE"] {
            Task.detached {
                var t: String
                do { let s = try await MLXSummarizer().summarize(LogReader.read(Sample.log).excerpt(), model: try LocalModel.open(folder)); t = "OK \(s.model), \(s.text.count) characters" } catch { t = "FAILED \(error.localizedDescription)" }
                try? t.write(toFile: out + "/summary-check.txt", atomically: true, encoding: .utf8)
            }
        }
        Delegate.model = m; _model = StateObject(wrappedValue: m)
    }
    var body: some Scene {
        Window("Portora", id: "main") { RootView(model).frame(minWidth: 1200, minHeight: 700).ignoresSafeArea() }
            .windowStyle(.hiddenTitleBar).defaultSize(width: 1400, height: 780)
            .commands { PortoraCommands(model) }
    }
}
PortoraApp.main()
