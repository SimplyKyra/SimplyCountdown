//
//  CountdownListView.swift
//  SimplyCountdown
//
//  Reads real data now; the full list (sections, tag styling) arrives in step 5.
//

import SwiftUI
import SwiftData
import UserSettings

struct CountdownListView: View {
    @Environment(NavigationCoordinator.self) private var nav
    @Query(sort: \Countdown.targetDate) private var countdowns: [Countdown]

    var body: some View {
        @Bindable var nav = nav
        Group {
            if countdowns.isEmpty {
                ContentUnavailableView(
                    "Nothing to count yet",
                    systemImage: "hourglass",
                    description: Text("Add something you're waiting for.")
                )
            } else {
                List(selection: $nav.countdownsSelection) {
                    ForEach(countdowns) { countdown in
                        NavigationLink(value: StringConstants.entrySecondaryDestination.countdownDetail(countdown)) {
                            VStack(alignment: .leading) {
                                Text(countdown.title)
                                Text(countdown.targetDate, format: .dateTime.weekday(.wide).month().day())
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle("Countdowns")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("New Countdown", systemImage: "plus") {
                    nav.countdownsSelection = .newCountdown
                }
            }
        }
    }
}

#Preview {
    NavigationStack {
        CountdownListView()
    }
    .environment(NavigationCoordinator())
    .modelContainer(PreviewSampleData.container)
}
