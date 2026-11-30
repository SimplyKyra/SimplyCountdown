//
//  WatchSyncService.swift
//  SimplyCountdown (iOS app)
//
//  Pushes a small snapshot of countdowns to the paired watch. Chosen over a watch-side
//  CloudKit store (see CLAUDE.md): the watch only reads, a snapshot stays correct as
//  time passes (counting happens at draw time), and it reaches the watch widget
//  without waiting on a watch CloudKit import.
//
//  - updateApplicationContext: latest state wins, delivered when the watch wakes; the
//    system also wakes the watch app in the background to receive it.
//  - transferCurrentComplicationUserInfo: wakes it sooner, within a daily budget, but
//    only while a complication is on the active face.
//

import Foundation
import SwiftData
import WatchConnectivity

@MainActor
final class WatchSyncService: NSObject {
    static let shared = WatchSyncService()

    private var containerProvider: (() -> ModelContainer?)?
    /// The last payload sent, to skip identical resends.
    private var lastSentData: Data?

    private var session: WCSession? {
        WCSession.isSupported() ? WCSession.default : nil
    }

    /// Called once at launch. Takes a provider rather than a container because the
    /// app's container loads through BaseModelContainerStore.
    func start(containerProvider: @escaping () -> ModelContainer?) {
        self.containerProvider = containerProvider
        guard let session else { return }
        session.delegate = self
        session.activate()
    }

    /// Builds and sends the current snapshot. Safe to call often: it does nothing
    /// without a paired watch with the app installed, or when nothing changed.
    func pushSnapshot() {
        guard
            let session,
            session.activationState == .activated,
            session.isPaired,
            session.isWatchAppInstalled,
            let container = containerProvider?()
        else { return }

        let descriptor = FetchDescriptor<Countdown>(sortBy: [SortDescriptor(\.targetDate)])
        guard let countdowns = try? container.mainContext.fetch(descriptor) else { return }

        let now = Date.now
        let payload = WatchSnapshotPayload.make(from: countdowns.map(\.snapshot), now: now, calendar: .autoupdatingCurrent)

        // Compare without the timestamp, so an unchanged list isn't resent.
        let comparable = try? JSONEncoder().encode(payload.countdowns)
        guard comparable != lastSentData, let data = try? payload.encoded() else { return }

        do {
            let message = [WatchSnapshotPayload.messageKey: data]
            try session.updateApplicationContext(message)
            if session.isComplicationEnabled, session.remainingComplicationUserInfoTransfers > 0 {
                session.transferCurrentComplicationUserInfo(message)
            }
            lastSentData = comparable
        } catch {
#if DEBUG
            print("⚠️ Watch snapshot not sent: \(error)")
#endif
        }
    }
}

extension WatchSyncService: WCSessionDelegate {
    nonisolated func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        Task { @MainActor in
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
