//
//  CalendarMoveChecker.swift
//  SimplyCountdown
//
//  On launch and on coming back to the app, checks whether a linked calendar event
//  has moved, and asks gently. Never changes anything silently, and never asks for
//  calendar access itself (with no access it just does nothing).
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
        let hasTime: Bool
    }

    /// The move being asked about right now. One at a time.
    var current: Move?
    @ObservationIgnored private var queue: [Move] = []

    func check(in context: ModelContext) {
        let service = CalendarService.shared
        guard service.access == .granted, current == nil, queue.isEmpty else { return }

        let descriptor = FetchDescriptor<Countdown>(predicate: #Predicate { $0.calendarEventIdentifier != nil })
        guard let linked = try? context.fetch(descriptor) else { return }

        queue = linked.compactMap { countdown in
            guard
                let identifier = countdown.calendarEventIdentifier,
                let eventDate = service.currentStartDate(forEventIdentifier: identifier),
                Self.hasMoved(known: countdown.calendarLastKnownDate, now: eventDate)
            else { return nil }
            return Move(countdownID: countdown.persistentModelID, title: countdown.title, newDate: eventDate, hasTime: countdown.hasTime)
        }
        showNext()
    }

    /// "Update": move the countdown to the event's new date.
    func accept(_ move: Move, in context: ModelContext) {
        if let countdown: Countdown = try? context.existingModel(for: move.countdownID) {
            countdown.targetDate = countdown.hasTime ? move.newDate : Calendar.current.startOfDay(for: move.newDate)
            countdown.calendarLastKnownDate = move.newDate
            countdown.lastUpdated = .now
            try? context.save()
            CountdownChanges.didChange()
        }
        showNext()
    }

    /// "Keep as is": remember the new date so this move isn't asked about again.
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

    /// A minute's slack so rounding between devices never counts as a move.
    nonisolated static func hasMoved(known: Date?, now: Date) -> Bool {
        guard let known else { return false }
        return abs(known.timeIntervalSince(now)) >= 60
    }
}

extension CalendarMoveChecker.Move {
    var message: String {
        let when = hasTime
            ? newDate.formatted(.dateTime.weekday(.wide).month(.wide).day().hour().minute())
            : newDate.formatted(.dateTime.weekday(.wide).month(.wide).day())
        return "It's now \(when)."
    }
}
