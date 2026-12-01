//
//  CalendarEventPicker.swift
//  SimplyCountdown
//
//  Shaped like Simply TBR's Libby import: a sheet with a sectioned list, and the
//  ones already brought in shown greyed out ("Already in Stack" there). Picking one
//  hands it back to fill the new-countdown form; nothing is saved here.
//

import SwiftUI
import SwiftData

struct CalendarEventPicker: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Query private var countdowns: [Countdown]

    let onPick: (CalendarEventSummary) -> Void

    private enum Phase {
        case asking
        case denied
        case loaded([CalendarEventSummary])
    }

    @State private var phase: Phase = .asking

    var body: some View {
        NavigationStack {
            content
                .navigationTitle("Pick from Calendar")
#if os(iOS)
                .navigationBarTitleDisplayMode(.inline)
#endif
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") { dismiss() }
                    }
                }
        }
        .task {
            let service = CalendarService.shared
            if await service.requestAccess() {
                phase = .loaded(service.upcomingEvents())
            } else {
                phase = .denied
            }
        }
    }

    @ViewBuilder private var content: some View {
        switch phase {
        case .asking:
            ProgressView()
        case .denied:
            ContentUnavailableView {
                Label("Calendar is off", systemImage: "calendar.badge.exclamationmark")
            } description: {
                Text("That's okay. You can type the date in yourself. To pick from your calendar later, turn on Calendars for Simply Countdown in Settings.")
            } actions: {
                Button("Open Settings") {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        openURL(url)
                    }
                }
                Button("Type it in instead") { dismiss() }
            }
        case .loaded(let events):
            if events.isEmpty {
                ContentUnavailableView(
                    "Nothing coming up",
                    systemImage: "calendar",
                    description: Text("There's nothing on your calendar for the next year.")
                )
            } else {
                EventList(events: events, alreadyLinked: alreadyLinkedIDs) { event in
                    onPick(event)
                    dismiss()
                }
            }
        }
    }

    private var alreadyLinkedIDs: Set<String> {
        Set(countdowns.compactMap(\.calendarEventIdentifier))
    }
}

private struct EventList: View {
    let events: [CalendarEventSummary]
    let alreadyLinked: Set<String>
    let onPick: (CalendarEventSummary) -> Void

    var body: some View {
        let available = events.filter { !alreadyLinked.contains($0.id) }
        let linked = events.filter { alreadyLinked.contains($0.id) }
        List {
            ForEach(CalendarEventSections.group(available, now: .now, calendar: .current)) { section in
                Section(section.title) {
                    ForEach(section.events) { event in
                        Button {
                            onPick(event)
                        } label: {
                            EventRow(event: event)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            if !linked.isEmpty {
                Section {
                    ForEach(linked) { event in
                        EventRow(event: event)
                            .opacity(0.5)
                    }
                } header: {
                    Text("Already a countdown")
                }
            }
        }
    }
}

private struct EventRow: View {
    let event: CalendarEventSummary

    var body: some View {
        HStack(spacing: 10) {
            Circle()
                .fill(event.calendarColor)
                .frame(width: 10, height: 10)
            VStack(alignment: .leading, spacing: 2) {
                Text(event.title)
                    .font(.skBody())
                    .foregroundStyle(Color.skText)
                Text(event.isAllDay
                     ? event.startDate.formatted(.dateTime.weekday(.wide).month().day())
                     : event.startDate.formatted(.dateTime.weekday(.wide).month().day().hour().minute()))
                    .font(.skBody(.caption))
                    .foregroundStyle(Color.skSlate)
            }
            Spacer(minLength: 0)
        }
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}
