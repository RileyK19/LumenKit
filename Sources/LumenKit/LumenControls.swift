//
//  LumenControls.swift
//  LumenKit
//
//  Created by Riley Koo on 12/12/26.
//

import SwiftUI

// MARK: - Shared error alert

private struct LumenErrorAlert: ViewModifier {
    let title: LocalizedStringKey
    @Binding var message: String?

    func body(content: Content) -> some View {
        content.alert(
            title,
            isPresented: Binding(
                get: { message != nil },
                set: { if !$0 { message = nil } }
            )
        ) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(message ?? "")
        }
    }
}

private func lumenMessage(for error: Error) -> String {
    if case LumenError.deleteNotSupported = error {
        return "This app's data destination doesn't support deleting data."
    }
    return "Check your connection and try again."
}

// MARK: - Consent toggle

public struct LumenConsentToggle: View {
    private let title: LocalizedStringKey

    public init(_ title: LocalizedStringKey = "Share anonymous usage") {
        self.title = title
    }

    public var body: some View {
        Toggle(title, isOn: Binding(
            get: { Lumen.shared.consent == .granted },
            set: { Lumen.shared.setConsent(granted: $0) }
        ))
    }
}

// MARK: - Clear waiting events

public struct LumenClearPendingButton: View {
    private let title: LocalizedStringKey

    public init(_ title: LocalizedStringKey = "Clear waiting events") {
        self.title = title
    }

    public var body: some View {
        Button(title) { Lumen.shared.clearPending() }
            .disabled(Lumen.shared.pendingEvents.isEmpty)
    }
}

// MARK: - Delete my data

public struct LumenDeleteDataButton: View {
    private let title: LocalizedStringKey
    @State private var isConfirming = false
    @State private var isWorking = false
    @State private var errorMessage: String?

    public init(_ title: LocalizedStringKey = "Delete my data") {
        self.title = title
    }

    public var body: some View {
        Button(title, role: .destructive) { isConfirming = true }
            .disabled(isWorking)
            .confirmationDialog(
                "Delete the data shared from this device?",
                isPresented: $isConfirming,
                titleVisibility: .visible
            ) {
                Button("Delete", role: .destructive) { run() }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This removes everything shared under your anonymous ID. It can't be undone.")
            }
            .modifier(LumenErrorAlert(title: "Couldn't delete", message: $errorMessage))
    }

    private func run() {
        isWorking = true
        Task {
            do { try await Lumen.shared.deleteMyData() }
            catch { errorMessage = lumenMessage(for: error) }
            isWorking = false
        }
    }
}

// MARK: - Reset ID

public struct LumenResetIDButton: View {
    private let title: LocalizedStringKey
    @State private var isConfirming = false
    @State private var isWorking = false
    @State private var errorMessage: String?

    public init(_ title: LocalizedStringKey = "Reset my ID") {
        self.title = title
    }

    public var body: some View {
        Button(title) { isConfirming = true }
            .disabled(isWorking)
            .confirmationDialog(
                "Reset your anonymous ID?",
                isPresented: $isConfirming,
                titleVisibility: .visible
            ) {
                Button("Reset and delete old data", role: .destructive) { run(deleteOldData: true) }
                Button("Reset only") { run(deleteOldData: false) }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("You'll get a new random ID. If you don't delete old data, it stays on the server but can no longer be linked to you.")
            }
            .modifier(LumenErrorAlert(title: "Couldn't reset", message: $errorMessage))
    }

    private func run(deleteOldData: Bool) {
        isWorking = true
        Task {
            do { try await Lumen.shared.resetID(deleteOldData: deleteOldData) }
            catch { errorMessage = lumenMessage(for: error) }
            isWorking = false
        }
    }
}

// MARK: - All of it, ready to drop into a Form

public struct LumenControlSections: View {
    public init() {}

    public var body: some View {
        Section {
            LumenConsentToggle()
            LumenClearPendingButton()
            LumenResetIDButton()
            LumenDeleteDataButton()
        } header: {
            Text("Your data")
        }
    }
}
