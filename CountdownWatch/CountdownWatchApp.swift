//
//  CountdownWatchApp.swift
//  CountdownWatch
//
//  Read-only in v1: countdowns arrive from the iPhone over WatchConnectivity.
//

import SwiftUI

@main
struct CountdownWatchApp: App {
    @State private var store = WatchCountdownStore.shared

    init() {
        WatchSessionReceiver.shared.activate()
    }

    var body: some Scene {
        WindowGroup {
            WatchCountdownList()
                .environment(store)
                .tint(.skLavender)
        }
        // watchOS wakes the app in the background when the phone sends something.
        // Give the session a moment to hand it over before the task ends.
        .backgroundTask(.watchConnectivity) {
            WatchSessionReceiver.shared.activate()
            for _ in 0..<50 where WatchSessionReceiver.shared.hasContentPending {
                try? await Task.sleep(for: .milliseconds(200))
            }
        }
    }
}
