import Foundation

public struct LocString: Sendable, CustomStringConvertible, ExpressibleByStringLiteral {
    public let key: String
    public let localizedValue: String

    public init(_ key: String, tableName: String? = nil, bundle: Bundle? = nil) {
        self.key = key
        let b = bundle ?? .main
        self.localizedValue = b.localizedString(forKey: key, value: nil, table: tableName)
        #if DEBUG
        let captured = self.localizedValue
        Task {
            await RuntimeCollector.shared.record(
                key: key,
                displayedText: captured
            )
        }
        #endif
    }

    public init(stringLiteral value: String) {
        self.init(value)
    }

    public var description: String { localizedValue }
}
