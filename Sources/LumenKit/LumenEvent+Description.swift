//
//  LumenEvent+Description.swift
//  LumenKit
//
//  Created by Riley Koo on 12/12/26.
//

import Foundation

extension LumenEvent {
    /// Plain-language one-liner shown in the list.
    var summary: String {
        switch name {
        case Name.appOpen:
            return "Opened the app"
        case Name.screenView:
            if let screen { return "Opened \(screen)" }
            return "Viewed a screen"
        default:
            return name
        }
    }

    struct DetailLine: Identifiable {
        let label: String
        let value: String
        var id: String { label }
    }

    /// The raw facts, shown when a row is expanded.
    var detailLines: [DetailLine] {
        var lines = [DetailLine(label: "Event", value: name)]
        if let screen { lines.append(DetailLine(label: "Screen", value: screen)) }
        lines.append(DetailLine(
            label: "Time",
            value: timestamp.formatted(date: .abbreviated, time: .standard)
        ))
        lines.append(DetailLine(label: "App", value: appID))
        if let appVersion { lines.append(DetailLine(label: "App version", value: appVersion)) }
        lines.append(DetailLine(label: "iOS version", value: osVersion))
        return lines
    }
}
