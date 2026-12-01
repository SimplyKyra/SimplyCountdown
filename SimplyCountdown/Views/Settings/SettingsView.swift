//
//  SettingsView.swift
//  SimplyCountdown
//

import SwiftUI
import UserSettings
import StandAloneViews
import WidgetKit

struct SettingsView: View {
    @State private var refreshed = false

    var body: some View {
        List {
            Section {
                Button("Refresh Widgets", systemImage: "arrow.clockwise.circle") {
                    // Forced, so the watch gets it even when nothing changed.
                    WidgetCenter.shared.reloadAllTimelines()
                    WatchSyncService.shared.pushSnapshot(force: true)
                    refreshed = true
                }
            } footer: {
                if refreshed {
                    Text("Sent. Your widgets and watch will catch up in a moment.")
                }
            }

            Section {
                NavigationLink(value: StringConstants.entrySecondaryDestination.settingsCounting) {
                    Label("How to count here", systemImage: "moon.zzz")
                }
            } footer: {
                Text("This device only. Your countdowns themselves sync everywhere.")
            }

            Section {
                NavigationLink(value: StringConstants.entrySecondaryDestination.settingsWatch) {
                    Label("Apple Watch", systemImage: "applewatch")
                }
            }

            Section {
                NavigationLink(value: StringConstants.entrySecondaryDestination.settingsWidgetsHelp) {
                    Label("Widgets", systemImage: "square.text.square")
                }
            } header: {
                Text("Help")
            } footer: {
                Text("Putting a countdown on your Home Screen, Lock Screen or watch.")
            }

            Section {
                NavigationLink(value: StringConstants.entrySecondaryDestination.settingsAbout) {
                    Label("About", systemImage: "info.circle")
                }
            } header: {
                Text("For grown-ups")
            } footer: {
                Text("Links to the website and email. A grown-up answers a quick question first.")
            }
        }
        .navigationTitle("Settings")
    }
}

/// The house About screen (base package), behind `ParentGated` in
/// GetViewForInnerDestination. Left out on purpose for a kid audience: the
/// "other apps" list (live App Store fetch, store links) and the newsletter sign-up.
/// Add `appStoreURL` once there's an App Store ID.
struct CountdownAboutView: View {
    var body: some View {
        BaseAboutView(
            appName: SharedConstants.appName,
            appDescription: "A calm countdown to the things you're waiting for, good and hard.",
            privacyPolicyURL: StringConstants.urlPrivacyPolicy,
            termsURL: StringConstants.urlTermsConditions,
            supportEmailURL: StringConstants.getEmailURL(addedString: "- Questions"),
            websiteURL: StringConstants.urlAppMainPage,
            featureRequestEmailURL: StringConstants.getEmailURL(addedString: "- Feature Requests"),
            // The licenses ask for credit. Not bundled yet (see CLAUDE.md, Look), but
            // they will be before release.
            acknowledgements: [
                Acknowledgement(name: "Playfair Display", purpose: "The numbers and titles, by Claus Eggers Sørensen",
                                license: "SIL Open Font License", url: URL(string: "https://fonts.google.com/specimen/Playfair+Display")),
                Acknowledgement(name: "Nunito", purpose: "The everyday text, by Vernon Adams",
                                license: "SIL Open Font License", url: URL(string: "https://fonts.google.com/specimen/Nunito")),
                Acknowledgement(name: "Caveat", purpose: "The handwritten countdown names, by Impallari Type",
                                license: "SIL Open Font License", url: URL(string: "https://fonts.google.com/specimen/Caveat")),
            ],
            showsMoreApps: false
        )
    }
}
