//
//  LumenConsentView.swift
//  LumenKit
//
//  Created by Riley Koo on 12/12/26.
//


import SwiftUI

/// The default consent prompt. Usable as a sheet (via `.lumenConsentSheet`) or embedded anywhere.
public struct LumenConsentView: View {
    @Environment(\.dismiss) private var dismiss

    private let title: LocalizedStringKey
    private let message: LocalizedStringKey
    private let allowLabel: LocalizedStringKey
    private let denyLabel: LocalizedStringKey
    private let footnote: LocalizedStringKey?
    private let onDecision: ((Bool) -> Void)?

    public init(
        title: LocalizedStringKey = "Help improve this app",
        message: LocalizedStringKey = "Share anonymous usage data so the developer can see what's working. It's off unless you turn it on.",
        allowLabel: LocalizedStringKey = "Share",
        denyLabel: LocalizedStringKey = "Don't Share",
        footnote: LocalizedStringKey? = "You can change this anytime in Settings.",
        onDecision: ((Bool) -> Void)? = nil
    ) {
        self.title = title
        self.message = message
        self.allowLabel = allowLabel
        self.denyLabel = denyLabel
        self.footnote = footnote
        self.onDecision = onDecision
    }

    public var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                Image(systemName: "chart.bar.xaxis")
                    .font(.system(size: 44))
                    .foregroundStyle(.tint)
                    .accessibilityHidden(true)

                Text(title)
                    .font(.title2.bold())
                    .multilineTextAlignment(.center)

                Text(message)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)

                VStack(alignment: .leading, spacing: 10) {
                    Label("Which screens you open", systemImage: "rectangle.stack")
                    Label("When you open the app", systemImage: "clock")
                    Label("Never your content or personal info", systemImage: "hand.raised")
                }
                .font(.subheadline)
                .frame(maxWidth: .infinity, alignment: .leading)

                // Equal-weight buttons: same style, same size, no nudging.
                HStack(spacing: 12) {
                    Button { decide(false) } label: {
                        Text(denyLabel).frame(maxWidth: .infinity)
                    }
                    Button { decide(true) } label: {
                        Text(allowLabel).frame(maxWidth: .infinity)
                    }
                }
                .buttonStyle(.bordered)
                .controlSize(.large)

                if let footnote {
                    Text(footnote)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
            }
            .padding(24)
        }
        .presentationDetents([.medium, .large])
    }

    private func decide(_ granted: Bool) {
        Lumen.shared.setConsent(granted: granted)
        onDecision?(granted)
        dismiss()
    }
}