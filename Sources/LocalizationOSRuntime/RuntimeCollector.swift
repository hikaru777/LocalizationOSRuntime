import Foundation

public actor RuntimeCollector {
    public static let shared = RuntimeCollector()

    #if DEBUG
    private var buffer: [RuntimeEvent] = []
    private var transport: RuntimeTransport?
    private var flushTask: Task<Void, Never>?
    private let bufferLimit = 50
    private let flushInterval: TimeInterval = 2.0
    private var configuration: RuntimeConfiguration = .default

    public func configure(_ configuration: RuntimeConfiguration) {
        self.configuration = configuration
        if configuration.isEnabled {
            transport = RuntimeTransport(configuration: configuration)
            startPeriodicFlush()
        }
    }

    public func record(key: String, displayedText: String, viewName: String? = nil) {
        guard configuration.isEnabled else { return }
        let event = RuntimeEvent(key: key, displayedText: displayedText, viewName: viewName)
        buffer.append(event)
        if buffer.count >= bufferLimit {
            Task { await flush() }
        }
    }

    private func flush() async {
        guard !buffer.isEmpty, let transport else { return }
        let events = buffer
        buffer.removeAll()
        await transport.send(events: events)
    }

    private func startPeriodicFlush() {
        flushTask?.cancel()
        flushTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(2))
                await self?.flush()
            }
        }
    }
    #else
    public func configure(_ configuration: RuntimeConfiguration) {}
    public func record(key: String, displayedText: String, viewName: String? = nil) {}
    #endif
}
