//
//  View+Lumen.swift
//  LumenKit
//
//  Created by Riley Koo on 12/7/26.
//

import SwiftUI

public extension View {
    /// Attach once to your root view inside `WindowGroup`.
    func lumen(_ destination: some LumenDestination) -> some View {
        modifier(LumenConfigurationModifier(destination: destination))
    }

    /// Attach to any screen you want counted.
    func trackScreen(_ name: String) -> some View {
        modifier(TrackScreenModifier(name: name))
    }
    
    /// Automatically presents the consent sheet while the user hasn't decided.
    /// Use `when:` to control timing, e.g. `.lumenConsentSheet(when: launchCount >= 3)`.
    func lumenConsentSheet(when isEnabled: Bool = true) -> some View {
        modifier(LumenConsentSheetModifier(isEnabled: isEnabled))
    }
}

private struct LumenConfigurationModifier<D: LumenDestination>: ViewModifier {
    let destination: D

    func body(content: Content) -> some View {
        content.onAppear {
            Lumen.shared.configure(destination: destination)
        }
    }
}

private struct TrackScreenModifier: ViewModifier {
    let name: String

    func body(content: Content) -> some View {
        content.onAppear {
            Lumen.shared.track(LumenEvent.Name.screenView, screen: name)
        }
    }
}

private struct LumenConsentSheetModifier: ViewModifier {
    let isEnabled: Bool
    @State private var isPresented = false

    func body(content: Content) -> some View {
        content
            .sheet(isPresented: $isPresented) {
                LumenConsentView()
                    .interactiveDismissDisabled() // must pick one button; no silent swipe-away
            }
            .onAppear(perform: update)
            .onChange(of: isEnabled) { update() }
    }

    private func update() {
        if isEnabled && !Lumen.shared.hasDecidedConsent {
            isPresented = true
        }
    }
}
