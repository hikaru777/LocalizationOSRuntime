import SwiftUI

extension Text {
    public init(loc key: String, tableName: String? = nil, bundle: Bundle? = nil) {
        let b = bundle ?? .main
        let localized = b.localizedString(forKey: key, value: nil, table: tableName)
        self.init(localized)
        #if DEBUG
        Task {
            await RuntimeCollector.shared.record(
                key: key,
                displayedText: localized
            )
        }
        #endif
    }
}
