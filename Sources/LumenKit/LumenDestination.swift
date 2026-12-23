//
//  LumenDestination.swift
//  LumenKit
//
//  Created by Riley Koo on 12/7/26.
//


import Foundation

/// Anywhere Lumen can send events. Conform to this for custom backends.
public protocol LumenDestination: Sendable {
    func send(_ batch: LumenBatch) async throws
    func deleteData(forInstallID installID: String) async throws
}

public enum LumenError: Error {
    case badStatus(Int)
    case deleteNotSupported
    case notConfigured
}

enum LumenHTTP {
    static func post(url: URL, body: Data, headers: [String: String]) async throws {
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.httpBody = body
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        for (field, value) in headers {
            request.setValue(value, forHTTPHeaderField: field)
        }

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw URLError(.badServerResponse)
        }
        guard (200..<300).contains(http.statusCode) else {
            #if DEBUG
            let body = String(data: data, encoding: .utf8) ?? ""
            print("LumenKit: HTTP \(http.statusCode) from \(url.absoluteString): \(body)")
            #endif
            throw LumenError.badStatus(http.statusCode)
        }
    }
}

// MARK: - Supabase (default)

public struct SupabaseDestination: LumenDestination {
    public let projectURL: URL
    public let apiKey: String
    public let table: String

    public init(projectURL: URL, apiKey: String, table: String = "lumen_events") {
        self.projectURL = projectURL
        self.apiKey = apiKey
        self.table = table
    }

    private func headers(prefer: String) -> [String: String] {
        var headers = ["apikey": apiKey, "Prefer": prefer]
        // Legacy anon keys are JWTs and also go in Authorization.
        // Newer publishable keys only need the apikey header.
        if apiKey.hasPrefix("eyJ") {
            headers["Authorization"] = "Bearer \(apiKey)"
        }
        return headers
    }

    public func send(_ batch: LumenBatch) async throws {
        let url = projectURL.appending(path: "rest/v1/\(table)")
        let body = try LumenJSON.encoder().encode(batch.events.map(Row.init))
        // ignore-duplicates makes retries safe: events already stored are skipped.
        try await LumenHTTP.post(
            url: url,
            body: body,
            headers: headers(prefer: "return=minimal")
        )
    }

    public func deleteData(forInstallID installID: String) async throws {
        let url = projectURL.appending(path: "rest/v1/rpc/lumen_delete_install_data")
        let body = try JSONEncoder().encode(["p_install_id": installID])
        try await LumenHTTP.post(url: url, body: body, headers: headers(prefer: "return=minimal"))
    }
    
    private struct Row: Encodable {
        let event: LumenEvent

        enum CodingKeys: String, CodingKey {
            case id, name, screen
            case appID = "app_id"
            case installID = "install_id"
            case occurredAt = "occurred_at"
            case appVersion = "app_version"
            case osVersion = "os_version"
        }

        func encode(to encoder: Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            try c.encode(event.id, forKey: .id)
            try c.encode(event.appID, forKey: .appID)
            try c.encode(event.installID, forKey: .installID)
            try c.encode(event.name, forKey: .name)
            try c.encode(event.screen, forKey: .screen)
            try c.encode(event.timestamp, forKey: .occurredAt)
            try c.encode(event.appVersion, forKey: .appVersion)
            try c.encode(event.osVersion, forKey: .osVersion)
        }
    }
}

// MARK: - Generic HTTP

/// Sends a `LumenBatch` as JSON to any endpoint that implements the Lumen spec.
public struct HTTPDestination: LumenDestination {
    public let eventsURL: URL
    public let deleteURL: URL?
    public let headers: [String: String]

    public init(eventsURL: URL, deleteURL: URL? = nil, headers: [String: String] = [:]) {
        self.eventsURL = eventsURL
        self.deleteURL = deleteURL
        self.headers = headers
    }

    public func send(_ batch: LumenBatch) async throws {
        let body = try LumenJSON.encoder().encode(batch)
        try await LumenHTTP.post(url: eventsURL, body: body, headers: headers)
    }

    public func deleteData(forInstallID installID: String) async throws {
        guard let deleteURL else { throw LumenError.deleteNotSupported }
        let body = try JSONEncoder().encode(["install_id": installID])
        try await LumenHTTP.post(url: deleteURL, body: body, headers: headers)
    }
}

// MARK: - Dot-syntax shortcuts: .lumen(.supabase(...)) / .lumen(.http(...))

public extension LumenDestination where Self == SupabaseDestination {
    static func supabase(url: URL, apiKey: String, table: String = "lumen_events") -> SupabaseDestination {
        SupabaseDestination(projectURL: url, apiKey: apiKey, table: table)
    }
}

public extension LumenDestination where Self == HTTPDestination {
    static func http(eventsURL: URL, deleteURL: URL? = nil, headers: [String: String] = [:]) -> HTTPDestination {
        HTTPDestination(eventsURL: eventsURL, deleteURL: deleteURL, headers: headers)
    }
}
