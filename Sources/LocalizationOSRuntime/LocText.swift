import SwiftUI

public struct LocText: View {
    private let key: String
    private let tableName: String?
    private let bundle: Bundle?

    public init(_ key: String, tableName: String? = nil, bundle: Bundle? = nil) {
        self.key = key
        self.tableName = tableName
        self.bundle = bundle
    }

    public var body: some View {
        let localized = localizedString
        Text(localized)
            .onAppear {
                #if DEBUG
                Task {
                    await RuntimeCollector.shared.record(
                        key: key,
                        displayedText: localized,
                        viewName: nil
                    )
                }
                #endif
            }
    }

    private var localizedString: String {
        let b = bundle ?? .main
        return b.localizedString(forKey: key, value: nil, table: tableName)
    }
}
