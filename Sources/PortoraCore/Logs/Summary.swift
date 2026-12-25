// What the window needs from a summary writer, without knowing which one it is.
import Foundation

public struct LogSummary: Equatable, Sendable {
    public let text: String, model: String, seconds: Double
    /// Numbers in the model's text that are not in the lines it was given. Shown as a warning.
    public let strays: [String]
    public init(text: String, model: String, seconds: Double, given: String) { self.text = text; self.model = model; self.seconds = seconds; strays = LogSummary.strays(text, given) }
    /// True when the log has errors that the model's text says nothing about.
    public func leavesOutErrors(of r: LogReport) -> Bool { r.count(.error) > 0 && !LogReader.error.matches(LogReader.calm.remove(text)) }
    static let number = Pattern(#"\d+([.,:]\d+)*"#)
    static func strays(_ t: String, _ given: String) -> [String] { let known = Set(number.all(given)); var seen = Set<String>(); return number.all(t).filter { !known.contains($0) && seen.insert($0).inserted } }
}
public protocol LogSummarizer: Sendable {
    /// The excerpt is the only log text the model sees.
    func summarize(_ excerpt: String, model: LocalModel) async throws -> LogSummary
}

/// An MLX model folder that is already on this Mac. Portora never downloads one.
public struct LocalModel: Equatable, Sendable {
    public let folder: URL, name: String, bytes: Int
    public enum Problem: LocalizedError, Equatable { case missing, incomplete(String), tooBig(Int, UInt64)
        public var errorDescription: String? {
            switch self {
            case .missing: "The chosen folder is no longer there."
            case .incomplete(let f): "That folder is not a complete MLX model: \(f) is missing."
            case .tooBig(let b, let m): "That model is \(Text.size(b)), too much for a Mac with \(m / 1_073_741_824) GB of memory."
            }
        }
    }
    public static func open(_ path: String, memory: UInt64 = ProcessInfo.processInfo.physicalMemory) throws -> LocalModel {
        let u = URL(fileURLWithPath: path, isDirectory: true), fm = FileManager.default
        var dir: ObjCBool = false
        guard fm.fileExists(atPath: path, isDirectory: &dir), dir.boolValue else { throw Problem.missing }
        for f in ["config.json", "tokenizer.json", "tokenizer_config.json"] where !fm.fileExists(atPath: path + "/" + f) { throw Problem.incomplete(f) }
        let weights = (try fm.contentsOfDirectory(atPath: path)).filter { $0.hasSuffix(".safetensors") }
        let bytes = weights.reduce(0) { n, f in n + ((try? u.appendingPathComponent(f).resolvingSymlinksInPath().resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0) }
        if bytes == 0 { throw Problem.incomplete("a .safetensors file") }
        if Double(bytes) > Double(memory) * 0.5 { throw Problem.tooBig(bytes, memory) }
        return LocalModel(folder: u, name: name(u), bytes: bytes)
    }
    /// Hugging Face caches name the folder after a revision, so the name is taken from further up.
    static func name(_ u: URL) -> String {
        if let m = u.pathComponents.last(where: { $0.hasPrefix("models--") }) { return m.components(separatedBy: "--").last ?? u.lastPathComponent }
        return u.lastPathComponent
    }
}
