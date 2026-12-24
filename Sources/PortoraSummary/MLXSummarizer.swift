// Writes a short log summary with an MLX model that is already on this Mac. Nothing here can download one.
import Foundation
import Metal
import MLX
import MLXLLM
import MLXLMCommon
import Tokenizers
import PortoraCore

public struct MLXSummarizer: LogSummarizer {
    enum Problem: LocalizedError { case noMetal, noText
        var errorDescription: String? { switch self { case .noMetal: "This Mac has no Metal device for MLX to use."; case .noText: "The model wrote nothing useful. Try another model." } } }
    static let rules = "You read terminal logs. Using only the lines you are given, say in two or three short sentences what happened: the outcome, any error, and what to check next. Do not add facts, numbers or commands that are not in the lines."
    // One made-up example keeps small models short and on the subject.
    static let exampleLog = "WARN: warning: disk nearly full\nERROR: error: cannot open 'Pier.txt'\nRESULT: Copy finished", exampleAnswer = "The copy finished, but one error was reported: 'Pier.txt' could not be opened. There was also a warning that the disk is nearly full. Check that 'Pier.txt' exists, then copy it again."
    public init() {}

    public func summarize(_ excerpt: String, model: LocalModel) async throws -> LogSummary {
        guard MTLCreateSystemDefaultDevice() != nil else { throw Problem.noMetal }
        Memory.cacheLimit = 32 * 1024 * 1024
        defer { Memory.clearCache() }   // the model is loaded for one summary and then let go
        let start = Date()
        // withError turns a failure inside MLX into a thrown error instead of ending the app.
        let text = try await withError {
            let box = try await LLMModelFactory.shared.loadContainer(from: model.folder, using: FolderTokenizer())
            try Task.checkCancellation()
            let stream: AsyncStream<Generation> = try await box.perform { context in
                let input = try await context.processor.prepare(input: UserInput(chat: [.system(Self.rules), .user(Self.ask(Self.exampleLog)), .assistant(Self.exampleAnswer), .user(Self.ask(excerpt))]))
                return try generate(input: input, parameters: GenerateParameters(maxTokens: 140, temperature: 0), context: context)
            }
            var out = ""
            for await e in stream { if case .chunk(let c) = e { out += c } }
            return out
        }
        try Task.checkCancellation()
        let t = Self.tidy(text)
        if t.isEmpty { throw Problem.noText }
        return LogSummary(text: t, model: model.name, seconds: Date().timeIntervalSince(start), given: excerpt)
    }
    static func ask(_ lines: String) -> String { "Log lines:\n" + lines + "\n\nWhat happened?" }
    /// Drops the private reasoning some models print, and a last sentence that was cut short.
    static func tidy(_ s: String) -> String {
        var t = s
        if let e = t.range(of: "</think>") { t = String(t[e.upperBound...]) } else if t.contains("<think>") { return "" }
        t = t.trimmingCharacters(in: .whitespacesAndNewlines)
        if let l = t.last, !".!?".contains(l), let end = t.lastIndex(where: { ".!?".contains($0) }), t.distance(from: t.startIndex, to: end) > 40 { t = String(t[...end]) }
        return t
    }
}

/// Reads the tokenizer from the model folder.
struct FolderTokenizer: TokenizerLoader {
    func load(from directory: URL) async throws -> any MLXLMCommon.Tokenizer { Bridge(up: try await AutoTokenizer.from(modelFolder: directory)) }
    struct Bridge: MLXLMCommon.Tokenizer {
        let up: any Tokenizers.Tokenizer
        func encode(text: String, addSpecialTokens: Bool) -> [Int] { up.encode(text: text, addSpecialTokens: addSpecialTokens) }
        func decode(tokenIds: [Int], skipSpecialTokens: Bool) -> String { up.decode(tokens: tokenIds, skipSpecialTokens: skipSpecialTokens) }
        func convertTokenToId(_ token: String) -> Int? { up.convertTokenToId(token) }
        func convertIdToToken(_ id: Int) -> String? { up.convertIdToToken(id) }
        var bosToken: String? { up.bosToken }
        var eosToken: String? { up.eosToken }
        var unknownToken: String? { up.unknownToken }
        func applyChatTemplate(messages: [[String: any Sendable]], tools: [[String: any Sendable]]?, additionalContext: [String: any Sendable]?) throws -> [Int] {
            do { return try up.applyChatTemplate(messages: messages, tools: tools, additionalContext: additionalContext) }
            catch Tokenizers.TokenizerError.missingChatTemplate { throw MLXLMCommon.TokenizerError.missingChatTemplate }
        }
    }
}
