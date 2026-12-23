//
//  LumenEvent.swift
//  LumenKit
//
//  Created by Riley Koo on 12/7/26.
//


import Foundation

/// One analytics event. Field names on the wire match the database columns.
public struct LumenEvent: Codable, Identifiable, Hashable, Sendable {
    public let id: UUID
    public let installID: String
    public let name: String
    public let screen: String?
    public let timestamp: Date
    public let appVersion: String?
    public let osVersion: String
    public let appID: String
    
    enum CodingKeys: String, CodingKey {
        case id, name, screen
        case installID = "install_id"
        case timestamp = "occurred_at"
        case appVersion = "app_version"
        case osVersion = "os_version"
        case appID = "app_id"
    }

    init(name: String, screen: String? = nil, installID: String) {
        self.id = UUID()
        self.installID = installID
        self.name = name
        self.screen = screen
        self.timestamp = Date()
        self.appVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String
        let v = ProcessInfo.processInfo.operatingSystemVersion
        self.osVersion = "\(v.majorVersion).\(v.minorVersion).\(v.patchVersion)"
        self.appID = Bundle.main.bundleIdentifier ?? "unknown"
    }
}

public extension LumenEvent {
    enum Name {
        public static let appOpen = "app_open"
        public static let screenView = "screen_view"
    }
}

/// What a generic HTTP destination receives.
public struct LumenBatch: Codable, Sendable {
    public let schemaVersion: Int
    public let events: [LumenEvent]

    enum CodingKeys: String, CodingKey {
        case schemaVersion = "schema_version"
        case events
    }
}

enum LumenJSON {
    static func encoder() -> JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }

    static func decoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }
}
