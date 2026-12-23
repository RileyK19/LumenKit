//
//  LumenEventList.swift
//  LumenKit
//
//  Created by Riley Koo on 12/12/26.
//

import SwiftUI

/// The sections only, for embedding inside a developer's own `List` or `Form`.
public struct LumenEventSections: View {
    public init() {}

    public var body: some View {
        let lumen = Lumen.shared

        Section {
            if lumen.consent != .granted {
                Label("Sharing is off. Nothing is being collected.", systemImage: "checkmark.shield")
            }
            Text("These are the only things shared, and only while sharing is on. Your ID is random and isn't linked to you.")
                .font(.footnote)
                .foregroundStyle(.secondary)
            LabeledContent("Anonymous ID") {
                Text(lumen.installID)
                    .font(.caption.monospaced())
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .textSelection(.enabled)
            }
        }

        Section("Waiting to send") {
            if lumen.pendingEvents.isEmpty {
                Text("Nothing waiting").foregroundStyle(.secondary)
            } else {
                ForEach(lumen.pendingEvents) { EventRow(event: $0) }
            }
        }

        Section("Sent (last 7 days)") {
            if lumen.sentEvents.isEmpty {
                Text("Nothing sent yet").foregroundStyle(.secondary)
            } else {
                ForEach(lumen.sentEvents) { EventRow(event: $0) }
            }
        }
    }
}

/// A ready-made screen. Push it from your Settings, or use `LumenEventSections` inline.
public struct LumenEventList: View {
    public init() {}

    public var body: some View {
        List { LumenEventSections() }
            .navigationTitle("What's shared")
            .navigationBarTitleDisplayMode(.inline)
    }
}

private struct EventRow: View {
    let event: LumenEvent

    var body: some View {
        DisclosureGroup {
            ForEach(event.detailLines) { line in
                LabeledContent(line.label, value: line.value)
                    .font(.caption)
            }
        } label: {
            VStack(alignment: .leading, spacing: 2) {
                Text(event.summary)
                Text(event.timestamp, format: .dateTime.month().day().hour().minute())
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}
