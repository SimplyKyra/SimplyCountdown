//
//  WatchCountdownList.swift
//  CountdownWatch
//

import SwiftUI

struct WatchCountdownList: View {
    @Environment(WatchCountdownStore.self) private var store

    var body: some View {
        NavigationStack {
            Group {
                if store.countdowns.isEmpty {
                    ContentUnavailableView(
                        "Nothing to count yet",
                        systemImage: "hourglass",
                        description: Text("Add a countdown on your iPhone, then open the app there once.")
                    )
                } else {
                    TimelineView(.everyMinute) { context in
                        let defaults = DeviceCountDefaultsStore.load()
                        List(store.countdowns) { countdown in
                            NavigationLink(value: countdown) {
                                WatchCountdownRow(
                                    countdown: countdown,
                                    reading: CountdownCounter.reading(
                                        for: countdown.timing,
                                        deviceDefaults: defaults,
                                        now: context.date,
                                        calendar: .autoupdatingCurrent
                                    )
                                )
                            }
                        }
                    }
                }
            }
            .navigationTitle(SharedConstants.appName)
            .navigationDestination(for: CountdownSnapshot.self) { countdown in
                WatchCountdownDetail(countdown: countdown)
            }
        }
    }
}

private struct WatchCountdownRow: View {
    let countdown: CountdownSnapshot
    let reading: CountdownReading

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(countdown.title)
                .font(.skHandwritten(.headline))
                .lineLimit(1)
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                if let number = reading.numberText {
                    Text(number)
                        .font(.skTitle(.title3))
                        .foregroundStyle(Color.skLavender)
                    Text(reading.unitText.uppercased())
                        .font(.skUnit(.caption2))
                        .foregroundStyle(.secondary)
                } else {
                    Text(reading.unitText)
                        .font(.skBody(.footnote))
                        .foregroundStyle(.secondary)
                }
            }
        }
        .accessibilityElement(children: .combine)
    }
}

struct WatchCountdownDetail: View {
    let countdown: CountdownSnapshot

    var body: some View {
        TimelineView(.periodic(from: .now, by: countdown.timing.showSeconds ? 1 : 60)) { context in
            let reading = CountdownCounter.reading(
                for: countdown.timing,
                deviceDefaults: DeviceCountDefaultsStore.load(),
                now: context.date,
                calendar: .autoupdatingCurrent
            )
            ScrollView {
                VStack(spacing: 12) {
                    CountdownTagView(title: countdown.title, reading: reading, numberStyle: .title)
                        .padding(.vertical, 6)

                    if let note = CountdownCounter.note(
                        notes: countdown.notes,
                        dayOfNote: countdown.dayOfNote,
                        timing: countdown.timing,
                        now: context.date,
                        calendar: .autoupdatingCurrent
                    ) {
                        Text(note)
                            .font(.skHandwritten(.headline))
                            .foregroundStyle(Color.skLavender)
                            .multilineTextAlignment(.center)
                    }

                    if !countdown.checklist.isEmpty {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Getting ready")
                                .font(.skUnit(.caption2))
                                .foregroundStyle(.secondary)
                            ForEach(countdown.checklist) { item in
                                Label {
                                    Text(item.text)
                                        .strikethrough(item.isDone)
                                        .foregroundStyle(item.isDone ? .secondary : .primary)
                                } icon: {
                                    Image(systemName: item.isDone ? "checkmark.circle.fill" : "circle")
                                }
                                .font(.skBody(.footnote))
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            }
            .navigationTitle(countdown.title)
        }
    }
}
