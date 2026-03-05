// LocalizationOSRuntime.swift
// Single-file version — drop this file into any Xcode project.
// No SPM dependency required.
//
// MIT License
// Copyright (c) 2026 hikaru777
//
// Usage:
//   LocText("key")              — SwiftUI view (tracks key usage)
//   Text(loc: "key")            — Text extension (tracks key usage)
//   LocString("key").description — String lookup (tracks key usage)
//
// In Release builds, all tracking is compiled out (zero overhead).

import Foundation
import SwiftUI
#if DEBUG
import Network
#endif

// MARK: - RuntimeEvent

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

// MARK: - RuntimeConfiguration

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

// MARK: - RuntimeCollector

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

// MARK: - RuntimeTransport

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

        let payload = _TransportPayload(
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

private struct _TransportPayload: Codable {
    let bundleIdentifier: String
    let events: [RuntimeEvent]
}

// MARK: - LocText (SwiftUI View)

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

// MARK: - LocString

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

// MARK: - Text Extension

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
