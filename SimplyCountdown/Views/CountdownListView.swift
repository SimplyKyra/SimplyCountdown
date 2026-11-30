//
//  CountdownListView.swift
//  SimplyCountdown
//

import SwiftUI
import SwiftData
import UserSettings

struct CountdownListView: View {
    @Environment(NavigationCoordinator.self) private var nav
    @Query(sort: \Countdown.targetDate) private var countdowns: [Countdown]

    @State private var showAdd = false

    var body: some View {
        @Bindable var nav = nav
        // Re-sorts into Coming up / Done as time passes, and keeps each row's count fresh.
        TimelineView(.everyMinute) { context in
            let calendar = Calendar.autoupdatingCurrent
            let defaults = DeviceCountDefaultsStore.load()
            let upcoming = countdowns.filter { !CountdownCounter.isDone($0.timing, now: context.date, calendar: calendar) }
            // Most recent first, so the one that just happened is on top.
            let done = countdowns.filter { CountdownCounter.isDone($0.timing, now: context.date, calendar: calendar) }.reversed()

            Group {
                if countdowns.isEmpty {
                    ContentUnavailableView {
                        Label("Nothing to count yet", systemImage: "hourglass")
                    } description: {
                        Text("Add something you're waiting for.")
                    } actions: {
                        Button("New Countdown") { showAdd = true }
                            .buttonStyle(.borderedProminent)
                    }
                } else {
                    List(selection: $nav.countdownsSelection) {
                        if !upcoming.isEmpty {
                            Section("Coming up") {
                                ForEach(upcoming) { countdown in
                                    row(countdown, now: context.date, calendar: calendar, defaults: defaults)
                                }
                            }
                        }
                        if !done.isEmpty {
                            Section("Done") {
                                ForEach(Array(done)) { countdown in
                                    row(countdown, now: context.date, calendar: calendar, defaults: defaults)
                                }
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
                    showAdd = true
                }
            }
        }
        .sheet(isPresented: $showAdd) {
            CountdownAdd { countdown in
                nav.countdownsSelection = .countdownDetail(countdown)
            }
        }
    }

    private func row(_ countdown: Countdown, now: Date, calendar: Calendar, defaults: DeviceCountDefaults) -> some View {
        NavigationLink(value: StringConstants.entrySecondaryDestination.countdownDetail(countdown)) {
            CountdownRow(
                countdown: countdown,
                reading: CountdownCounter.reading(for: countdown.timing, deviceDefaults: defaults, now: now, calendar: calendar)
            )
        }
    }
}

private struct CountdownRow: View {
    let countdown: Countdown
    let reading: CountdownReading

    var body: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 2) {
                Text(countdown.title)
                    .font(.skHandwritten(.title3))
                    .foregroundStyle(Color.skText)
                Text(countdown.whenText)
                    .font(.skBody(.caption))
                    .foregroundStyle(Color.skSlate)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 0) {
                if let number = reading.numberText {
                    Text(number)
                        .font(.skTitle(.title2))
                        .foregroundStyle(Color.skMulberry)
                }
                Text(reading.numberText == nil ? reading.unitText : reading.unitText.uppercased())
                    .font(.skUnit(.caption2))
                    .foregroundStyle(Color.skSlate)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    NavigationStack {
        CountdownListView()
    }
    .environment(NavigationCoordinator())
    .modelContainer(PreviewSampleData.container)
}
