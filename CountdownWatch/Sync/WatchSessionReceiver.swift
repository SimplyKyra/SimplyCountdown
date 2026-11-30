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

    init() {
        reloadFromDisk()
    }

    func reloadFromDisk() {
        let payload = WatchSnapshotStore.load()
        countdowns = payload?.countdowns ?? []
        lastUpdated = payload?.generated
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
        guard
            let data = message[WatchSnapshotPayload.messageKey] as? Data,
            let payload = try? WatchSnapshotPayload.decode(data),
            payload.version <= WatchSnapshotPayload.currentVersion
        else { return }

        if WatchSnapshotStore.save(payload) {
            WidgetCenter.shared.reloadAllTimelines()
            Task { @MainActor in
                WatchCountdownStore.shared.reloadFromDisk()
            }
        }
    }
}
