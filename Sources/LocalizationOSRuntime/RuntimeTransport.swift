import Foundation
#if DEBUG
import Network
#endif

actor RuntimeTransport {
    #if DEBUG
    private let configuration: RuntimeConfiguration
    private var connection: NWConnection?
    private var browser: NWBrowser?
    private var discoveredEndpoint: NWEndpoint?

    init(configuration: RuntimeConfiguration) {
        self.configuration = configuration
        Task { await self.startBrowsing() }
    }

    func send(events: [RuntimeEvent]) async {
        guard let endpoint = discoveredEndpoint else { return }

        if connection == nil {
            let conn = NWConnection(to: endpoint, using: .tcp)
            conn.start(queue: .global(qos: .utility))
            connection = conn
        }

        guard let connection else { return }

        let payload = TransportPayload(
            bundleIdentifier: configuration.bundleIdentifier,
            events: events
        )

        guard let data = try? JSONEncoder().encode(payload) else { return }
        var lengthPrefix = UInt32(data.count).bigEndian
        let lengthData = Data(bytes: &lengthPrefix, count: 4)

        connection.send(content: lengthData + data, completion: .contentProcessed { _ in })
    }

    private func startBrowsing() {
        let descriptor = NWBrowser.Descriptor.bonjour(type: "_localizationos._tcp", domain: nil)
        let browser = NWBrowser(for: descriptor, using: .tcp)

        browser.browseResultsChangedHandler = { [weak self] results, _ in
            guard let self else { return }
            if let result = results.first {
                Task { await self.setEndpoint(result.endpoint) }
            }
        }

        browser.start(queue: .global(qos: .utility))
        self.browser = browser
    }

    private func setEndpoint(_ endpoint: NWEndpoint) {
        self.discoveredEndpoint = endpoint
    }
    #else
    init(configuration: RuntimeConfiguration) {}
    func send(events: [RuntimeEvent]) async {}
    #endif
}

struct TransportPayload: Codable {
    let bundleIdentifier: String
    let events: [RuntimeEvent]
}
