//
//  SettingsView.swift
//  SimplyCountdown
//

import SwiftUI
import UserSettings

struct SettingsView: View {
    var body: some View {
        List {
            NavigationLink("How to count on this device", value: StringConstants.entrySecondaryDestination.settingsCounting)
            NavigationLink("About", value: StringConstants.entrySecondaryDestination.settingsAbout)
        }
        .navigationTitle("Settings")
    }
}
