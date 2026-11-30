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
            // Replaced by CountdownDisplay (Display/Edit/Delete) in step 5.
            ContentUnavailableView(
                countdown.title,
                systemImage: "hourglass",
                description: Text(countdown.targetDate, format: .dateTime.weekday(.wide).month().day())
            )
        case .newCountdown:
            ContentUnavailableView("New countdown", systemImage: "plus", description: Text("Coming in step 5."))
        case .settingsCounting:
            ContentUnavailableView("How to count", systemImage: "moon.zzz", description: Text("Coming with the counting logic."))
        case .settingsAbout:
            ContentUnavailableView("About", systemImage: "info.circle")
        case .empty, .none:
            ContentUnavailableView(
                "Pick a countdown",
                systemImage: "hourglass",
                description: Text("Choose one from the list to see it here.")
            )
        }
    }
}
