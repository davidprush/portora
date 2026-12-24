// The choices on the Settings tab. Capture starts off.
import Foundation

public struct Preferences: Codable, Equatable, Sendable {
    public var theme = "huddy", capture = false, keep = Keep.week, modelFolder: String?
    public init() {}
    public init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        theme = try c.decodeIfPresent(String.self, forKey: .theme) ?? "huddy"
        capture = try c.decodeIfPresent(Bool.self, forKey: .capture) ?? false
        keep = try c.decodeIfPresent(Keep.self, forKey: .keep) ?? .week
        modelFolder = try c.decodeIfPresent(String.self, forKey: .modelFolder)
    }
}
