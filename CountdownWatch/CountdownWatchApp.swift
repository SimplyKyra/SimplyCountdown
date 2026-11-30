//
//  CountdownWatchApp.swift
//  CountdownWatch
//
//  Read-only for v1. Data arrives from the iPhone in step 7.
//

import SwiftUI

@main
struct CountdownWatchApp: App {
    var body: some Scene {
        WindowGroup {
            NavigationStack {
                ContentUnavailableView(
                    "Nothing to count yet",
                    systemImage: "hourglass",
                    description: Text("Add a countdown on your iPhone.")
                )
                .navigationTitle(SharedConstants.appNameShort)
            }
        }
    }
}
