//
//  CalendarService.swift
//  SimplyCountdown
//
//  EventKit, read-only. Access is requested only when she taps "Pick from my
//  calendar", never at launch. Without access everything still works by typing the
//  date in.
//

import EventKit
import SwiftUI

/// A plain copy of a calendar event: what the picker shows and the form copies.
struct CalendarEventSummary: Identifiable, Hashable {
    var id: String          // EKEvent.eventIdentifier
    var title: String
    var startDate: Date
    var isAllDay: Bool
    var calendarTitle: String
    var calendarColor: Color
}

@MainActor
final class CalendarService {
    static let shared = CalendarService()

    private let store = EKEventStore()

    enum Access {
        case granted
        case notAsked
        case denied
    }

    var access: Access {
        switch EKEventStore.authorizationStatus(for: .event) {
        case .fullAccess: .granted
        case .notDetermined: .notAsked
        default: .denied
        }
    }

    /// Asks for full access (only reading is ever done). Returns whether it was granted.
    func requestAccess() async -> Bool {
        if access == .granted { return true }
        return (try? await store.requestFullAccessToEvents()) ?? false
    }

    /// Upcoming events, soonest first.
    func upcomingEvents(days: Int = 365, now: Date = .now) -> [CalendarEventSummary] {
        guard access == .granted else { return [] }
        let end = Calendar.current.date(byAdding: .day, value: days, to: now) ?? now
        let predicate = store.predicateForEvents(withStart: now, end: end, calendars: nil)
        return store.events(matching: predicate)
            .filter { $0.eventIdentifier != nil }
            .sorted { $0.startDate < $1.startDate }
            .map(Self.summary)
    }

    /// The event's current start and whether it's all day, for the "it moved" check.
    /// Nil if it's gone or there's no access.
    func currentTiming(forEventIdentifier identifier: String) -> (start: Date, isAllDay: Bool)? {
        guard access == .granted, let event = store.event(withIdentifier: identifier) else { return nil }
        return (event.startDate, event.isAllDay)
    }

    private static func summary(_ event: EKEvent) -> CalendarEventSummary {
        CalendarEventSummary(
            id: event.eventIdentifier,
            title: event.title ?? "Untitled",
            startDate: event.startDate,
            isAllDay: event.isAllDay,
            calendarTitle: event.calendar?.title ?? "",
            calendarColor: event.calendar?.cgColor.map { Color(cgColor: $0) } ?? .skLavender
        )
    }
}

// MARK: - Grouping (pure, tested)

enum CalendarEventSections {
    struct Section: Identifiable, Equatable {
        var id: String { title }
        var title: String
        var events: [CalendarEventSummary]
    }

    /// "This week", "Next week", then one section per month ("January 2027").
    static func group(_ events: [CalendarEventSummary], now: Date, calendar: Calendar) -> [Section] {
        let thisWeek = calendar.dateInterval(of: .weekOfYear, for: now)
        let nextWeek = thisWeek.flatMap { calendar.dateInterval(of: .weekOfYear, for: $0.end) }

        var sections: [Section] = []
        for event in events {
            let title: String
            if let thisWeek, thisWeek.contains(event.startDate) {
                title = "This week"
            } else if let nextWeek, nextWeek.contains(event.startDate) {
                title = "Next week"
            } else {
                title = event.startDate.formatted(.dateTime.month(.wide).year())
            }
            if sections.last?.title == title {
                sections[sections.count - 1].events.append(event)
            } else {
                sections.append(Section(title: title, events: [event]))
            }
        }
        return sections
    }
}
