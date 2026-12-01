//
//  WatchStatusView.swift
//  SimplyCountdown
//
//  Shows what the phone knows about sending to the watch, so a quiet failure can
//  be seen instead of guessed at.
//

import SwiftUI

struct WatchStatusView: View {
    private var sync: WatchSyncService { .shared }

    var body: some View {
        let status = sync.status
        Form {
            Section {
                LabeledContent("Connection", value: status.activation)
                LabeledContent("Watch paired", value: status.isPaired ? "Yes" : "No")
                LabeledContent("App on watch", value: status.isWatchAppInstalled ? "Yes" : "No")
            }

            Section {
                if let lastSent = status.lastSent {
                    LabeledContent("Last sent", value: lastSent.formatted(date: .omitted, time: .standard))
                    LabeledContent("Countdowns sent", value: (status.lastSentCount ?? 0).formatted())
                } else {
                    LabeledContent("Last sent", value: "Not yet")
                }
                if let problem = status.lastProblem {
                    Text(problem)
                        .foregroundStyle(Color.skMulberry)
                }
            } footer: {
                Text("Your countdowns go to the watch whenever something changes here. Open the app on the watch after sending.")
            }

            Section {
                Button("Send to Watch Now", systemImage: "applewatch.radiowaves.left.and.right") {
                    sync.pushSnapshot(force: true)
                }
            }
        }
        .navigationTitle("Apple Watch")
        .onAppear {
            sync.pushSnapshot()
        }
    }
}
