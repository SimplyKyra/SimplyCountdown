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

    private func at(_ day: Int, _ hour: Int = 0, _ minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour, minute: minute))!
    }

    private func decide(known: Date?, hasTime: Bool, start: Date, allDay: Bool) -> CalendarMoveChecker.Decision {
        CalendarMoveChecker.decide(known: known, countdownHasTime: hasTime, eventStart: start,
                                   eventIsAllDay: allDay, calendar: calendar)
    }

    @Test func smallDifferencesArentAMove() {
        #expect(decide(known: at(3, 10), hasTime: true, start: at(3, 10).addingTimeInterval(30), allDay: false) == .unchanged)
        #expect(decide(known: nil, hasTime: true, start: at(3, 10), allDay: false) == .unchanged)
    }

    @Test func aNewDayIsAlwaysAsked() {
        #expect(decide(known: at(3), hasTime: false, start: at(2), allDay: true) == .ask(switchesToTime: false))
        #expect(decide(known: at(3, 10), hasTime: true, start: at(4, 10), allDay: false) == .ask(switchesToTime: false))
    }

    /// Her homework case: all day on the 3rd, then 8 AM on the 3rd.
    @Test func allDayGainingATimeOffersExactTime() {
        #expect(decide(known: at(3), hasTime: false, start: at(3, 8), allDay: false) == .ask(switchesToTime: true))
        #expect(decide(known: at(3), hasTime: false, start: at(4, 8), allDay: false) == .ask(switchesToTime: true))
    }

    @Test func sameDayTimeChangeOnlyMattersWithATime() {
        #expect(decide(known: at(3, 8), hasTime: false, start: at(3, 9), allDay: false) == .recordQuietly)
        #expect(decide(known: at(3, 8), hasTime: true, start: at(3, 9), allDay: false) == .ask(switchesToTime: false))
    }

    @Test func timedEventBecomingAllDayKeepsHerTime() {
        #expect(decide(known: at(3, 8), hasTime: true, start: at(3), allDay: true) == .recordQuietly)
        let moved = CalendarMoveChecker.sameTime(as: at(3, 8, 30), on: at(5), calendar: calendar)
        #expect(moved == at(5, 8, 30))
    }
}
