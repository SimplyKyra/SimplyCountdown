//
//  WatchSyncService.swift
//  SimplyCountdown (iOS app)
//
//  Pushes a small snapshot of countdowns to the paired watch over WatchConnectivity.
//
//  - updateApplicationContext: latest state wins, delivered when the watch wakes; the
//    system also wakes the watch app in the background to receive it.
//  - transferCurrentComplicationUserInfo: wakes it sooner, within a daily budget, but
//    only while a complication is on the active face.
//
//  `status` is shown in Settings > Apple Watch so a silent failure can be seen.
//

import Foundation
import Observation
import SwiftData
import WatchConnectivity

@Observable
@MainActor
final class WatchSyncService: NSObject {
    static let shared = WatchSyncService()

    struct Status {
        var activation: String = "Not started"
        var isPaired = false
        var isWatchAppInstalled = false
        var lastSent: Date?
        var lastSentCount: Int?
        /// Why the last push didn't send, or the error it hit.
        var lastProblem: String?
    }

    private(set) var status = Status()

    @ObservationIgnored private var containerProvider: (() -> ModelContainer?)?
    /// The last list sent, to skip identical resends.
    @ObservationIgnored private var lastSentData: Data?

    private var session: WCSession? {
        WCSession.isSupported() ? WCSession.default : nil
    }

    /// Called once at launch. Takes a provider rather than a container because the
    /// app's container loads through BaseModelContainerStore.
    func start(containerProvider: @escaping () -> ModelContainer?) {
        self.containerProvider = containerProvider
        guard let session else {
            status.activation = "Not supported on this device"
            return
        }
        session.delegate = self
        session.activate()
        status.activation = "Activating…"
    }

    /// Builds and sends the current snapshot. Safe to call often. `force` resends
    /// even if nothing changed (the Send Now button).
    func pushSnapshot(force: Bool = false) {
        guard let session else { return }
        refreshStatus(from: session)

        guard session.activationState == .activated else {
            status.lastProblem = "Watch connection isn't active yet."
            return
        }
        guard session.isPaired else {
            status.lastProblem = "No Apple Watch is paired with this iPhone."
            return
        }
        guard session.isWatchAppInstalled else {
            status.lastProblem = "Simply Countdown isn't installed on the watch."
            return
        }
        guard let container = containerProvider?() else {
            status.lastProblem = "Countdowns haven't loaded yet."
            return
        }

        let descriptor = FetchDescriptor<Countdown>(sortBy: [SortDescriptor(\.targetDate)])
        let countdowns: [Countdown]
        do {
            countdowns = try container.mainContext.fetch(descriptor)
        } catch {
            status.lastProblem = "Couldn't read countdowns: \(error.localizedDescription)"
            return
        }

        let payload = WatchSnapshotPayload.make(from: countdowns.map(\.snapshot), now: .now, calendar: .autoupdatingCurrent)

        // Compare without the timestamp, so an unchanged list isn't resent.
        let comparable = try? JSONEncoder().encode(payload.countdowns)
        if !force, comparable == lastSentData { return }

        do {
            let message = [WatchSnapshotPayload.messageKey: try payload.encoded()]
            try session.updateApplicationContext(message)
            if session.isComplicationEnabled, session.remainingComplicationUserInfoTransfers > 0 {
                session.transferCurrentComplicationUserInfo(message)
            } else if force {
                // A queued transfer as well, so Send Now reaches a watch app that
                // isn't running yet.
                session.transferUserInfo(message)
            }
            lastSentData = comparable
            status.lastSent = .now
            status.lastSentCount = payload.countdowns.count
            status.lastProblem = nil
        } catch {
            status.lastProblem = "Sending failed: \(error.localizedDescription)"
        }
    }

    private func refreshStatus(from session: WCSession) {
        status.activation = switch session.activationState {
        case .activated: "Active"
        case .inactive: "Inactive"
        case .notActivated: "Not active"
        @unknown default: "Unknown"
        }
        status.isPaired = session.isPaired
        status.isWatchAppInstalled = session.isWatchAppInstalled
    }
}

extension WatchSyncService: WCSessionDelegate {
    nonisolated func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        let message = error?.localizedDescription
        Task { @MainActor in
            if let message {
                self.status.lastProblem = "Activation failed: \(message)"
            }
            self.pushSnapshot()
        }
    }

    nonisolated func sessionDidBecomeInactive(_ session: WCSession) {}

    nonisolated func sessionDidDeactivate(_ session: WCSession) {
        // Switching watches: reactivate so the new watch gets the snapshot.
        session.activate()
    }

    nonisolated func sessionWatchStateDidChange(_ session: WCSession) {
        Task { @MainActor in
            // The app may have just been installed on the watch.
            self.lastSentData = nil
            self.pushSnapshot()
        }
    }
}
