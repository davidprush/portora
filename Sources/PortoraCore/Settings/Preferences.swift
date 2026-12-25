// The choices on the Settings tab. Capture starts off. The theme starts as System, which follows macOS.
import Foundation

public struct Preferences: Codable, Equatable, Sendable {
    public static let choices = ["system", "dark", "light", "huddy", "huddy-slate"]
    public var theme = "system", capture = false, keep = Keep.week, modelFolder: String?
    /// Set once the saved theme has been checked for the move to System, so a later HUDdy or HUDdy Slate choice stays.
    public var themeSystemMoved = false
    public init() {}
    public init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        theme = try c.decodeIfPresent(String.self, forKey: .theme) ?? "system"
        capture = try c.decodeIfPresent(Bool.self, forKey: .capture) ?? false
        keep = try c.decodeIfPresent(Keep.self, forKey: .keep) ?? .week
        modelFolder = try c.decodeIfPresent(String.self, forKey: .modelFolder)
        themeSystemMoved = try c.decodeIfPresent(Bool.self, forKey: .themeSystemMoved) ?? false
    }
    /// A saved choice this version does not know is shown as System.
    public var choice: String { Preferences.choices.contains(theme) ? theme : "system" }
}
