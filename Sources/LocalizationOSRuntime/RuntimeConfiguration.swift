import Foundation

public struct RuntimeConfiguration: Sendable {
    public let isEnabled: Bool
    public let hostName: String
    public let port: UInt16
    public let bundleIdentifier: String

    public init(
        isEnabled: Bool = true,
        hostName: String = "localhost",
        port: UInt16 = 8940,
        bundleIdentifier: String = Bundle.main.bundleIdentifier ?? "unknown"
    ) {
        self.isEnabled = isEnabled
        self.hostName = hostName
        self.port = port
        self.bundleIdentifier = bundleIdentifier
    }

    public static let `default` = RuntimeConfiguration()
}
