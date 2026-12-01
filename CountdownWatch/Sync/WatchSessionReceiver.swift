//
//  WatchSessionReceiver.swift
//  CountdownWatch
//
//  Receives the iPhone's countdown snapshot, saves it for the watch widget, and
//  refreshes the widget and the app's list. Read-only: nothing goes back.
//

import Foundation
import Observation
import WatchConnectivity
import WidgetKit

@Observable
@MainActor
final class WatchCountdownStore {
    static let shared = WatchCountdownStore()

    private(set) var countdowns: [CountdownSnapshot] = []
    private(set) var lastUpdated: Date?

    // Diagnostics, shown at the bottom of the list.
    var sessionState = "Not started"
    var companionInstalled = false
    var lastReceived: Date?
    var lastProblem: String?
    let appGroupAvailable = WatchSnapshotStore.isAvailable

    init() {
        reloadFromDisk()
    }

    func reloadFromDisk() {
        guard let payload = WatchSnapshotStore.load() else { return }
        apply(payload)
    }

    /// Shows a received payload even if saving it to the App Group failed, so the
    /// app still works and the problem shows in diagnostics.
    func apply(_ payload: WatchSnapshotPayload) {
        if let lastUpdated, lastUpdated > payload.generated { return }
        countdowns = payload.countdowns
        lastUpdated = payload.generated
    }
}

/// Nonisolated: WatchConnectivity calls the delegate on a background queue, and the
/// target defaults to the main actor, which would trap at runtime.
nonisolated final class WatchSessionReceiver: NSObject, WCSessionDelegate, @unchecked Sendable {
    static let shared = WatchSessionReceiver()

    func activate() {
        guard WCSession.isSupported() else { return }
        let session = WCSession.default
        if session.delegate == nil {
            session.delegate = self
        }
        if session.activationState != .activated {
            session.activate()
        }
    }

    /// True while WatchConnectivity still has data on its way in.
    var hasContentPending: Bool {
        WCSession.isSupported() && WCSession.default.hasContentPending
    }

    // MARK: WCSessionDelegate (called on a background queue)

    func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        let state = switch activationState {
        case .activated: "Active"
        case .inactive: "Inactive"
        case .notActivated: "Not active"
        @unknown default: "Unknown"
        }
        let companion = session.isCompanionAppInstalled
        let problem = error.map { "Activation failed: \($0.localizedDescription)" }
        Task { @MainActor in
            let store = WatchCountdownStore.shared
            store.sessionState = state
            store.companionInstalled = companion
            if let problem { store.lastProblem = problem }
        }
        // Pick up whatever arrived while the app wasn't running.
        handle(session.receivedApplicationContext)
    }

    func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        handle(applicationContext)
    }

    func session(_ session: WCSession, didReceiveUserInfo userInfo: [String: Any] = [:]) {
        handle(userInfo)
    }

    private func handle(_ message: [String: Any]) {
        guard let data = message[WatchSnapshotPayload.messageKey] as? Data else { return }
        let payload: WatchSnapshotPayload
        do {
            payload = try WatchSnapshotPayload.decode(data)
        } catch {
            let text = "Couldn't read what the iPhone sent: \(error.localizedDescription)"
            Task { @MainActor in WatchCountdownStore.shared.lastProblem = text }
            return
        }

        let saved = WatchSnapshotStore.save(payload)
        if saved {
            WidgetCenter.shared.reloadAllTimelines()
        }
        Task { @MainActor in
            let store = WatchCountdownStore.shared
            store.apply(payload)
            store.lastReceived = .now
            store.lastProblem = (saved || !WatchSnapshotStore.isAvailable)
                ? (WatchSnapshotStore.isAvailable ? nil : "App Group storage isn't available, so the watch widget can't see countdowns.")
                : nil
        }
    }
}
