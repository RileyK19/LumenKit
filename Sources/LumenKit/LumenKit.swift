import Foundation
import UIKit

@Observable
@MainActor
public final class Lumen {
    public static let shared = Lumen()

    public enum Consent: String, Sendable {
        case notAsked, granted, denied
    }

    /// Nothing is recorded or sent unless this is `.granted`.
    public private(set) var consent: Consent
    public private(set) var installID: String

    /// True once the user has made a choice either way.
    public var hasDecidedConsent: Bool { consent != .notAsked }
    
    /// Events waiting to be sent, newest first.
    public var pendingEvents: [LumenEvent] { Array(pending.reversed()) }

    /// Events already sent (kept on this device for 7 days), newest first.
    public var sentEvents: [LumenEvent] { Array(sent.reversed()) }

    @ObservationIgnored private var destination: (any LumenDestination)?
    
    private var pending: [LumenEvent]
    private var sent: [LumenEvent]

    @ObservationIgnored private let pendingStore = EventStore(fileName: "pending.json")
    @ObservationIgnored private let sentStore = EventStore(fileName: "sent.json")
    @ObservationIgnored private let sentRetention: TimeInterval = 7 * 24 * 60 * 60
    @ObservationIgnored private let maxSent = 200
    
    @ObservationIgnored private var isFlushing = false
    @ObservationIgnored private var observers: [NSObjectProtocol] = []
    @ObservationIgnored private var backgroundTask: UIBackgroundTaskIdentifier = .invalid

    @ObservationIgnored private let batchSize = 50
    @ObservationIgnored private let flushThreshold = 20
    @ObservationIgnored private let maxPending = 1_000
    @ObservationIgnored private var isPausedForDeletion = false

    private enum Keys {
        static let consent = "lumen.consent"
        static let installID = "lumen.installID"
    }

    private init() {
        let defaults = UserDefaults.standard
        consent = Consent(rawValue: defaults.string(forKey: Keys.consent) ?? "") ?? .notAsked

        if let existing = defaults.string(forKey: Keys.installID) {
            installID = existing
        } else {
            let newID = UUID().uuidString
            defaults.set(newID, forKey: Keys.installID)
            installID = newID
        }

        pending = EventStore(fileName: "pending.json").load()
        sent = EventStore(fileName: "sent.json").load()
        trimSent()
    }

    // MARK: Setup

    /// Called by the `.lumen(_:)` modifier. Safe to call more than once; the first call wins.
    public func configure(destination: some LumenDestination) {
        guard self.destination == nil else { return }
        self.destination = destination
        observeLifecycle()
        track(LumenEvent.Name.appOpen)
        Task { await flush() }
    }

    // MARK: Consent (step 2 adds the default view on top of this)

    public func setConsent(granted: Bool) {
        consent = granted ? .granted : .denied
        UserDefaults.standard.set(consent.rawValue, forKey: Keys.consent)
        if !granted {
            pending.removeAll()
            pendingStore.save(pending)
        }
    }

    // MARK: Tracking

    func track(_ name: String, screen: String? = nil) {
        guard consent == .granted, !isPausedForDeletion else { return }

        pending.append(LumenEvent(name: name, screen: screen, installID: installID))
        if pending.count > maxPending {
            pending.removeFirst(pending.count - maxPending)
        }
        pendingStore.save(pending)

        if pending.count >= flushThreshold {
            Task { await flush() }
        }
    }

    // MARK: Sending

    func flush() async {
        #if DEBUG
        print("LumenKit: flush. consent=\(consent), configured=\(destination != nil), pending=\(pending.count)")
        #endif
        guard consent == .granted, !isPausedForDeletion, let destination, !isFlushing, !pending.isEmpty else { return }
        isFlushing = true
        defer { isFlushing = false }

        while consent == .granted, !pending.isEmpty {
            let batch = Array(pending.prefix(batchSize))
            do {
                try await destination.send(LumenBatch(schemaVersion: 1, events: batch))
            } catch {
                #if DEBUG
                print("LumenKit: send failed: \(error)")
                #endif
                return
            }
            // Step 3: move sent events into the "recently sent" log
            let sentIDs = Set(batch.map(\.id))
            pending.removeAll { sentIDs.contains($0.id) }
            pendingStore.save(pending)
            recordSent(batch)
        }
    }

    // MARK: App lifecycle

    private func observeLifecycle() {
        let center = NotificationCenter.default

        observers.append(center.addObserver(
            forName: UIApplication.willEnterForegroundNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.track(LumenEvent.Name.appOpen) }
        })

        observers.append(center.addObserver(
            forName: UIApplication.didEnterBackgroundNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.flushInBackground() }
        })
    }

    private func flushInBackground() {
        guard backgroundTask == .invalid else { return }
        backgroundTask = UIApplication.shared.beginBackgroundTask(withName: "Lumen flush") { [weak self] in
            MainActor.assumeIsolated { self?.endBackgroundTask() }
        }
        Task {
            await flush()
            endBackgroundTask()
        }
    }

    private func endBackgroundTask() {
        guard backgroundTask != .invalid else { return }
        UIApplication.shared.endBackgroundTask(backgroundTask)
        backgroundTask = .invalid
    }
    
    private func recordSent(_ events: [LumenEvent]) {
        sent.append(contentsOf: events)
        trimSent()
        sentStore.save(sent)
    }

    private func trimSent() {
        let cutoff = Date().addingTimeInterval(-sentRetention)
        sent.removeAll { $0.timestamp < cutoff }
        if sent.count > maxSent {
            sent.removeFirst(sent.count - maxSent)
        }
    }
    
    // MARK: - User controls

    /// Discards events that are waiting to be sent.
    public func clearPending() {
        pending.removeAll()
        pendingStore.save(pending)
    }

    /// Clears the on-device "recently sent" history. Doesn't affect the server.
    public func clearSentHistory() {
        sent.removeAll()
        sentStore.save(sent)
    }

    /// Deletes everything sent under the current anonymous ID, then clears local history.
    /// Works whether or not consent is currently granted.
    public func deleteMyData() async throws {
        guard let destination else { throw LumenError.notConfigured }
        isPausedForDeletion = true
        defer { isPausedForDeletion = false }

        clearPending() // so nothing new is sent under this ID
        try await destination.deleteData(forInstallID: installID)
        clearSentHistory()
    }

    /// Gives this device a fresh anonymous ID. If `deleteOldData` is true, the old ID's data
    /// is deleted first, and the ID is only reset if that succeeds.
    public func resetID(deleteOldData: Bool) async throws {
        if deleteOldData {
            try await deleteMyData()
        } else {
            clearPending() // waiting events still carry the old ID
        }
        let newID = UUID().uuidString
        UserDefaults.standard.set(newID, forKey: Keys.installID)
        installID = newID
    }
}
