//
//  SimplyCountdownApp.swift
//  SimplyCountdown
//
//  Created by Kyra Delaney on 11/30/26.
//

import SwiftUI
import SwiftData
import AppBase
import BaseViews
import UserSettings

#if !os(macOS)
import UIKit
#endif

private struct SimulatedLoadFailure: LocalizedError {
    var errorDescription: String? { "Simulated failure (-simulateDataLoadFailure launch argument)" }
}

/// CloudKit needs a device token for its silent pushes. No permission prompt.
@MainActor
private func registerForRemoteNotifications() {
#if os(macOS)
    NSApplication.shared.registerForRemoteNotifications()
#else
    UIApplication.shared.registerForRemoteNotifications()
#endif
}

@main
struct SimplyCountdownApp: App {
    @Environment(\.colorScheme) private var colorSchemeDefault
    @Environment(\.scenePhase) private var scenePhase

    @State private var nav = NavigationCoordinator()
    @State private var dataStore: BaseModelContainerStore

    /// When CloudKit brings in changes from another device: reload widgets (the base
    /// observer does that) and pass the news on to the watch.
    private let widgetSyncObserver: BaseWidgetSyncObserver

    init() {
        let store = BaseModelContainerStore(storeURL: SharedModelContainer.storeURL) {
            // Add `-simulateDataLoadFailure` to the scheme's launch arguments to see the
            // failure screen. Never true in a real build.
            if ProcessInfo.processInfo.arguments.contains("-simulateDataLoadFailure") {
                throw SimulatedLoadFailure()
            }
            return try SharedModelContainer.makeContainer()
        }
        _dataStore = State(initialValue: store)

        // The observer's notifications arrive on the main queue.
        widgetSyncObserver = BaseWidgetSyncObserver(onChange: {
            MainActor.assumeIsolated {
                WatchSyncService.shared.pushSnapshot()
            }
        })

        // Captures `store` directly, not the @State wrapper, which isn't readable yet.
        WatchSyncService.shared.start(containerProvider: { store.modelContainer })
    }

    var body: some Scene {
        WindowGroup {
            Group {
                if let modelContainer = dataStore.modelContainer {
                    EntryRootView()
                        .modelContainer(modelContainer)
                        .task {
                            registerForRemoteNotifications()
#if DEBUG
                            // Add `-seedSampleData` to the scheme's launch arguments to fill
                            // an empty store with the preview samples.
                            if ProcessInfo.processInfo.arguments.contains("-seedSampleData"),
                               (try? modelContainer.mainContext.fetchCount(FetchDescriptor<Countdown>())) == 0 {
                                PreviewSampleData.insertSamples(into: modelContainer.mainContext)
                                try? modelContainer.mainContext.save()
                            }
#endif
                        }
                } else {
                    BaseDataLoadFailureView(
                        description: "Your countdowns should still be there. I just ran into a problem opening them right now. Try again, or if that doesn't help, email me the details below and I'll help sort it out.",
                        diagnosticSummary: dataStore.loadError ?? "Unknown error",
                        emailAddress: StringConstants.myEmail,
                        emailSubject: "\(SharedConstants.appName) Help - Couldn't Open App",
                        emailPrompt: "Anything else that might help? For example: did you just update the app, restore from a backup, or switch devices recently?",
                        retry: { dataStore.load() }
                    )
                }
            }
            .preferredColorScheme(nav.myColorScheme ?? colorSchemeDefault)
            .tint(nav.myAccentColor ?? .skMulberry)
            .environment(nav)
        }
        .onChange(of: scenePhase) { _, phase in
            // Catches the day rolling over and anything synced while away.
            if phase == .active {
                WatchSyncService.shared.pushSnapshot()
            }
        }
    }
}
