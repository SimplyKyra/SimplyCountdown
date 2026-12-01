//
//  ChecklistWidgetTiming.swift
//  SimplyCountdown
//
//  When a countdown's getting-ready list appears on the large widget. Weeks out, a
//  list of things to pack is just worry on the Home Screen; the day before, it's
//  useful. Widgets only: in the app the list always shows, so a kid who needs to know
//  what's coming can always look.
//

import Foundation

nonisolated enum ChecklistWidgetTiming: Int, CaseIterable, Identifiable, Codable, Sendable {
    case always = -1
    case aWeekBefore = 7
    case threeDaysBefore = 3
    case twoDaysBefore = 2
    case theDayBefore = 1
    case onTheDay = 0

    var id: Int { rawValue }

    var displayName: String {
        switch self {
        case .always: "Always"
        case .aWeekBefore: "From a week before"
        case .threeDaysBefore: "From 3 days before"
        case .twoDaysBefore: "From 2 days before"
        case .theDayBefore: "From the day before"
        case .onTheDay: "Just on the day"
        }
    }

    /// Whether the list shows on widgets at `now`. Counted in sleeps, so "the day
    /// before" starts at midnight, like the count itself.
    func isShowing(timing: CountdownTiming, now: Date, calendar: Calendar) -> Bool {
        guard self != .always else { return true }
        return CountdownCounter.sleeps(from: now, to: timing.targetDate, calendar: calendar) <= rawValue
    }
}
