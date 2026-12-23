//
//  EventStore.swift
//  LumenKit
//
//  Created by Riley Koo on 12/7/26.
//


import Foundation

/// Persists a list of events to disk so they survive restarts.
struct EventStore {
    private let fileURL: URL

    init(fileName: String) {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let directory = base.appending(path: "LumenKit", directoryHint: .isDirectory)
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        fileURL = directory.appending(path: fileName)
    }

    func load() -> [LumenEvent] {
        guard let data = try? Data(contentsOf: fileURL) else { return [] }
        return (try? LumenJSON.decoder().decode([LumenEvent].self, from: data)) ?? []
    }

    func save(_ events: [LumenEvent]) {
        guard let data = try? LumenJSON.encoder().encode(events) else { return }
        try? data.write(to: fileURL, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
    }
}
