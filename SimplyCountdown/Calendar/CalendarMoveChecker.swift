//
//  CalendarMoveChecker.swift
//  SimplyCountdown
//
//  On launch and on coming back to the app, checks whether a linked calendar event
//  has moved, and asks gently. Never changes the countdown silently, and never asks
//  for calendar access itself (with no access it just does nothing).
//
//  Only asks about changes the countdown would show. A just-the-day countdown doesn't
//  care that its event moved from 8 to 9 on the same day, so that's recorded quietly.
//  The one same-day change worth asking about there: an all-day event that now has a
//  time, which offers to count to the exact time.
//
//  Several changes before the next check are one question, about where the event is
//  now. Several countdowns are asked about one at a time.
//

import SwiftUI
import SwiftData
import StandAloneViews

@Observable
@MainActor
final class CalendarMoveChecker {
    struct Move: Identifiable {
        var id: PersistentIdentifier { countdownID }
        let countdownID: PersistentIdentifier
        let title: String
        let newDate: Date
        let eventIsAllDay: Bool
        /// The countdown's kind as it is now.
        let hasTime: Bool
        /// Updating would turn a just-the-day countdown into an exact-time one.
        let switchesToTime: Bool
    }

    /// What a calendar change means for one countdown.
    enum Decision: Equatable {
        case unchanged
        /// Moved, but not in a way this countdown shows. Remember the new date, don't ask.
        case recordQuietly
        case ask(switchesToTime: Bool)
    }

    /// The move being asked about right now. One at a time.
    var current: Move?
    @ObservationIgnored private var queue: [Move] = []

    func check(in context: ModelContext) {
        let service = CalendarService.shared
        guard service.access == .granted, current == nil, queue.isEmpty else { return }

        let descriptor = FetchDescriptor<Countdown>(predicate: #Predicate { $0.calendarEventIdentifier != nil })
        guard let linked = try? context.fetch(descriptor) else { return }

        var recorded = false
        for countdown in linked {
            guard
                let identifier = countdown.calendarEventIdentifier,
                let event = service.currentTiming(forEventIdentifier: identifier)
            else { continue }

            switch Self.decide(known: countdown.calendarLastKnownDate, countdownHasTime: countdown.hasTime,
                               eventStart: event.start, eventIsAllDay: event.isAllDay, calendar: .current) {
            case .unchanged:
                break
            case .recordQuietly:
                countdown.calendarLastKnownDate = event.start
                recorded = true
            case .ask(let switchesToTime):
                queue.append(Move(countdownID: countdown.persistentModelID, title: countdown.title,
                                  newDate: event.start, eventIsAllDay: event.isAllDay,
                                  hasTime: countdown.hasTime, switchesToTime: switchesToTime))
            }
        }
        if recorded { try? context.save() }
        showNext()
    }

    /// "Update": move the countdown to where the event is now.
    func accept(_ move: Move, in context: ModelContext) {
        if let countdown: Countdown = try? context.existingModel(for: move.countdownID) {
            let calendar = Calendar.current
            if move.switchesToTime {
                countdown.hasTime = true
                countdown.countStyle = countdown.countStyle.normalized(hasTime: true)
            }
            if !countdown.hasTime {
                countdown.targetDate = calendar.startOfDay(for: move.newDate)
            } else if move.eventIsAllDay {
                // An all-day event has no time to copy: keep the countdown's own time on the new day.
                countdown.targetDate = Self.sameTime(as: countdown.targetDate, on: move.newDate, calendar: calendar)
            } else {
                countdown.targetDate = move.newDate
            }
            countdown.calendarLastKnownDate = move.newDate
            countdown.lastUpdated = .now
            try? context.save()
            CountdownChanges.didChange()
        }
        showNext()
    }

    /// "Keep it as is": remember the new date so this move isn't asked about again.
    func decline(_ move: Move, in context: ModelContext) {
        if let countdown: Countdown = try? context.existingModel(for: move.countdownID) {
            countdown.calendarLastKnownDate = move.newDate
            try? context.save()
        }
        showNext()
    }

    private func showNext() {
        current = queue.isEmpty ? nil : queue.removeFirst()
    }

    // MARK: Pure (tested)

    nonisolated static func decide(known: Date?, countdownHasTime: Bool, eventStart: Date,
                                   eventIsAllDay: Bool, calendar: Calendar) -> Decision {
        // A minute's slack so rounding between devices never counts as a move.
        guard let known, abs(known.timeIntervalSince(eventStart)) >= 60 else { return .unchanged }

        // All-day events start at midnight, so a known midnight start means it was all day.
        let gainedATime = !eventIsAllDay && known == calendar.startOfDay(for: known)
        let switchesToTime = !countdownHasTime && gainedATime

        if !calendar.isDate(known, inSameDayAs: eventStart) {
            return .ask(switchesToTime: switchesToTime)
        }
        if countdownHasTime {
            // Same day, new time. Became all day: there's no time to move to, keep hers.
            return eventIsAllDay ? .recordQuietly : .ask(switchesToTime: false)
        }
        return switchesToTime ? .ask(switchesToTime: true) : .recordQuietly
    }

    nonisolated static func sameTime(as time: Date, on day: Date, calendar: Calendar) -> Date {
        let parts = calendar.dateComponents([.hour, .minute, .second], from: time)
        return calendar.date(bySettingHour: parts.hour ?? 0, minute: parts.minute ?? 0,
                             second: parts.second ?? 0, of: day) ?? day
    }
}

extension CalendarMoveChecker.Move {
    var showsTime: Bool { (hasTime || switchesToTime) && !eventIsAllDay }

    var alertTitle: String {
        switchesToTime ? "\(title) has a time now" : "\(title) moved on your calendar"
    }

    var message: String {
        let when = showsTime
            ? newDate.formatted(.dateTime.weekday(.wide).month(.wide).day().hour().minute())
            : newDate.formatted(.dateTime.weekday(.wide).month(.wide).day())
        return switchesToTime
            ? "It's now \(when). Count down to that exact time?"
            : "It's now \(when)."
    }

    var acceptLabel: String {
        switchesToTime ? "Count to the exact time" : "Update the countdown"
    }
}
