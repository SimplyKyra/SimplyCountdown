//
//  SettingsView.swift
//  SimplyCountdown
//

import SwiftUI
import UserSettings

struct SettingsView: View {
    var body: some View {
        List {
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
                NavigationLink(value: StringConstants.entrySecondaryDestination.settingsAbout) {
                    Label("About", systemImage: "info.circle")
                }
            }
        }
        .navigationTitle("Settings")
    }
}

struct AboutView: View {
    private var version: String {
        let info = Bundle.main.infoDictionary
        let short = info?["CFBundleShortVersionString"] as? String ?? "?"
        let build = info?["CFBundleVersion"] as? String ?? "?"
        return "\(short) (\(build))"
    }

    var body: some View {
        List {
            Section {
                Text("A calm countdown to the things you're waiting for, good and hard.")
                    .font(.skBody())
                LabeledContent("Version", value: version)
            }
            Section {
                Link("simplykyra.com", destination: URL(string: "https://www.simplykyra.com")!)
                Link("Email me", destination: URL(string: "mailto:\(StringConstants.myEmail)")!)
            }
        }
        .navigationTitle(SharedConstants.appName)
    }
}
