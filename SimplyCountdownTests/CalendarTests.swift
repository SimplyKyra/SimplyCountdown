//
//  CalendarTests.swift
//  SimplyCountdownTests
//

import Foundation
import SwiftUI
import Testing
@testable import SimplyCountdown

@MainActor
struct CalendarTests {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/Los_Angeles")!
        calendar.firstWeekday = 1 // Sunday
        return calendar
    }

    private func date(_ month: Int, _ day: Int, year: Int = 2026) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 10))!
    }

    private func event(_ title: String, _ start: Date) -> CalendarEventSummary {
        CalendarEventSummary(id: title, title: title, startDate: start, isAllDay: false, calendarTitle: "Home", calendarColor: .blue)
    }

    @Test func groupsIntoThisWeekNextWeekThenMonths() {
        // Wed Dec 2 2026. This week: Nov 29 to Dec 5. Next week: Dec 6 to 12.
        let now = date(12, 2)
        let events = [
            event("Ortho", date(12, 3)),
            event("Party", date(12, 8)),
            event("Recital", date(12, 20)),
            event("Beach", date(1, 10, year: 2027)),
        ]
        let sections = CalendarEventSections.group(events, now: now, calendar: calendar)
        #expect(sections.map(\.title).prefix(2) == ["This week", "Next week"])
        #expect(sections.count == 4)
        #expect(sections[2].events.map(\.title) == ["Recital"])
        #expect(sections[3].events.map(\.title) == ["Beach"])
    }

    @Test func smallDifferencesArentAMove() {
        let known = date(12, 3)
        #expect(!CalendarMoveChecker.hasMoved(known: known, now: known.addingTimeInterval(30)))
        #expect(CalendarMoveChecker.hasMoved(known: known, now: known.addingTimeInterval(3_600)))
        #expect(!CalendarMoveChecker.hasMoved(known: nil, now: known))
    }
}
