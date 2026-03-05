import Foundation

public struct RuntimeEvent: Sendable, Codable {
    public let key: String
    public let displayedText: String
    public let viewName: String?
    public let timestamp: Date

    public init(key: String, displayedText: String, viewName: String? = nil, timestamp: Date = Date()) {
        self.key = key
        self.displayedText = displayedText
        self.viewName = viewName
        self.timestamp = timestamp
    }
}
