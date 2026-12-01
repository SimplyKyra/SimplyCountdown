//
//  GetViewForInnerDestination.swift
//  SimplyCountdown
//

import SwiftUI
import UserSettings

struct GetViewForInnerDestination: View {
    let destination: StringConstants.entrySecondaryDestination?

    var body: some View {
        switch destination {
        case .countdownDetail(let countdown):
            CountdownDisplay(countdown: countdown)
        case .settingsCounting:
            DeviceCountingSettingsView()
        case .settingsWatch:
            WatchStatusView()
        case .settingsAbout:
            AboutView()
        case .empty, .none:
            ContentUnavailableView(
                "Pick a countdown",
                systemImage: "hourglass",
                description: Text("Choose one from the list to see it here.")
            )
        }
    }
}
