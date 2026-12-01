//
//  WidgetsHelpView.swift
//  SimplyCountdown
//
//  Every sibling app has a widget help page; here the widgets are the main surface,
//  so it matters more. Written so a kid can follow it: short steps, plain words.
//

import SwiftUI
import WidgetKit

struct WidgetsHelpView: View {
    @State private var refreshed = false

    var body: some View {
        List {
            Section {
                Text("Widgets show your countdown without opening the app. Each one can show a different countdown, and count a different way.")
                    .font(.skBody())
            }

            HelpSteps(title: "Home Screen", systemImage: "apps.iphone", steps: [
                "Press and hold an empty spot until the apps wiggle.",
                "Tap Edit, then Add Widget.",
                "Find Simply Countdown and pick a size.",
                "Big ones show a little calendar and your getting-ready list. You can tick things off right there.",
            ])

            HelpSteps(title: "Lock Screen", systemImage: "lock.iphone", steps: [
                "Press and hold the Lock Screen, then tap Customize.",
                "Tap the Lock Screen, then the space under the time.",
                "Pick Simply Countdown.",
            ])

            HelpSteps(title: "Apple Watch", systemImage: "applewatch", steps: [
                "Turn the Digital Crown up from the watch face to see the Smart Stack.",
                "Press and hold, then tap the plus to add Simply Countdown.",
                "Or press and hold the watch face, tap Edit, and add it there.",
            ])

            HelpSteps(title: "Choosing the countdown", systemImage: "hand.tap", steps: [
                "Press and hold a widget and tap Edit Widget.",
                "Pick which countdown it shows. Leave it empty to always show the next one coming up.",
                "Pick how it counts: sleeps, days, or time left. Auto uses this device's setting.",
            ])

            Section {
                Text("Widgets update on their own, usually at midnight and as the day gets close. If one looks behind, this nudges them.")
                    .font(.skBody())
                Button("Refresh Widgets", systemImage: "arrow.clockwise.circle") {
                    WidgetCenter.shared.reloadAllTimelines()
                    WatchSyncService.shared.pushSnapshot(force: true)
                    refreshed = true
                }
            } header: {
                Text("Looks out of date?")
            } footer: {
                if refreshed {
                    Text("Sent. Give it a moment.")
                }
            }
        }
        .navigationTitle("Widgets")
    }
}

private struct HelpSteps: View {
    let title: String
    let systemImage: String
    let steps: [String]

    var body: some View {
        Section {
            ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Text("\(index + 1)")
                        .font(.skBody(.headline))
                        .foregroundStyle(Color.skMulberry)
                        .monospacedDigit()
                    Text(step)
                        .font(.skBody())
                }
                .accessibilityElement(children: .combine)
            }
        } header: {
            Label(title, systemImage: systemImage)
        }
    }
}

#Preview {
    NavigationStack {
        WidgetsHelpView()
    }
}
