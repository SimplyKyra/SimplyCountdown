//
//  CountdownTimelinePlanner.swift
//  SimplyCountdown
//
//  Decides when a widget timeline needs an entry, so each widget draws the right
//  thing without asking WidgetKit for more reloads than it needs. Pure and tested.
//
//  Entries inside one timeline are cheap; reloads are what the system budgets. So
//  a timeline covers a good stretch ahead and asks to reload at its end.
//

import Foundation

nonisolated enum CountdownTimelinePlanner {
    struct Plan: Equatable, Sendable {
        /// Dates to draw an entry at, first one is `now`.
        var entryDates: [Date]
        /// When to ask for a fresh timeline.
        var reloadAfter: Date
    }

    /// How many midnights ahead a sleeps/days timeline covers.
    static let midnightsAhead = 7
    /// How many minute entries a "time left" timeline holds in its last day.
    static let maxMinuteEntries = 180

    static func plan(
        for timing: CountdownTiming,
        style: CountStyle,
        now: Date,
        calendar: Calendar
    ) -> Plan {
        let nextMidnight = midnight(after: now, calendar: calendar)

        // Done is terminal: one entry, check back tomorrow in case it's been edited.
        if CountdownCounter.isDone(timing, now: now, calendar: calendar) {
            return Plan(entryDates: [now], reloadAfter: nextMidnight)
        }

        let usesTimeNow: Bool = {
            guard timing.hasTime else { return false }
            switch style {
            case .timeLeft: return true
            case .sleepsThenTime: return calendar.isDate(now, inSameDayAs: timing.targetDate)
            default: return false
            }
        }()

        if usesTimeNow {
            return timePlan(for: timing, now: now, calendar: calendar)
        }

        // Sleeps / days (and sleeps-then-time before the day): one entry per midnight,
        // which also rotates the note.
        var dates = [now]
        var cursor = nextMidnight
        let targetDayStart = calendar.startOfDay(for: timing.targetDate)
        for _ in 0..<midnightsAhead {
            // A timed countdown turns to done mid-day on its day.
            if timing.hasTime, timing.targetDate > now, timing.targetDate < cursor {
                dates.append(timing.targetDate)
                break
            }
            dates.append(cursor)
            // Sleeps-then-time switches to minute counting at the start of the day:
            // stop there and reload, so the next plan is a time plan.
            if style == .sleepsThenTime, cursor >= targetDayStart {
                break
            }
            cursor = midnight(after: cursor, calendar: calendar)
        }
        return Plan(entryDates: dates, reloadAfter: dates.last ?? nextMidnight)
    }

    private static func timePlan(for timing: CountdownTiming, now: Date, calendar: Calendar) -> Plan {
        let target = timing.targetDate

        // Seconds on: the view uses a live `.timer` text, so only the switch to done
        // matters, plus midnight (the note rotates, the getting-ready list may appear).
        if timing.showSeconds {
            let nextMidnight = midnight(after: now, calendar: calendar)
            let next = min(nextMidnight, target)
            return Plan(entryDates: [now, next], reloadAfter: next)
        }

        var dates = [now]
        let remaining = target.timeIntervalSince(now)

        if remaining > 86_400 {
            // More than a day out the text reads "3d 4h": an entry each hour is enough.
            var cursor = nextBoundary(after: now, every: 3_600, calendar: calendar)
            let end = now.addingTimeInterval(86_400)
            while cursor < end, cursor < target {
                dates.append(cursor)
                cursor = cursor.addingTimeInterval(3_600)
            }
        } else {
            // Within a day: an entry each minute, capped, ending on the target.
            var cursor = nextBoundary(after: now, every: 60, calendar: calendar)
            while cursor < target, dates.count <= maxMinuteEntries {
                dates.append(cursor)
                cursor = cursor.addingTimeInterval(60)
            }
            if cursor >= target {
                dates.append(target)
            }
        }
        return Plan(entryDates: dates, reloadAfter: dates.last ?? target)
    }

    // MARK: Helpers

    static func midnight(after date: Date, calendar: Calendar) -> Date {
        let start = calendar.startOfDay(for: date)
        return calendar.date(byAdding: .day, value: 1, to: start) ?? date.addingTimeInterval(86_400)
    }

    /// The next whole minute or hour after `date` (clock-aligned).
    private static func nextBoundary(after date: Date, every seconds: TimeInterval, calendar: Calendar) -> Date {
        let component: Calendar.Component = seconds >= 3_600 ? .hour : .minute
        let floored = calendar.dateInterval(of: component, for: date)?.start ?? date
        return floored.addingTimeInterval(seconds)
    }
}

// MARK: - Days-passing progress (medium widget dots, large widget strip)

nonisolated enum CountdownProgress {
    struct Day: Hashable, Sendable {
        var date: Date
        var isPast: Bool
        var isToday: Bool
        var isTarget: Bool
    }

    /// Filled and total dots, capped at `maxDots`. Long waits scale down so the row
    /// still fills in steadily.
    static func dots(created: Date, timing: CountdownTiming, now: Date, calendar: Calendar, maxDots: Int = 14) -> (filled: Int, total: Int) {
        let total = max(CountdownCounter.sleeps(from: created, to: timing.targetDate, calendar: calendar), 1)
        let left = CountdownCounter.sleeps(from: now, to: timing.targetDate, calendar: calendar)
        let elapsed = min(max(total - left, 0), total)
        guard total > maxDots else { return (elapsed, total) }
        let filled = Int((Double(elapsed) / Double(total) * Double(maxDots)).rounded(.down))
        return (filled, maxDots)
    }

    /// Whole weeks ending with the target's week, starting on `calendar.firstWeekday`,
    /// for the large widget's calendar. The target's week is the last row, so the big
    /// day is always on it.
    static func strip(timing: CountdownTiming, now: Date, calendar: Calendar, weeks: Int = 2) -> [Day] {
        let targetDay = calendar.startOfDay(for: timing.targetDate)
        let today = calendar.startOfDay(for: now)
        let targetWeekStart = calendar.dateInterval(of: .weekOfYear, for: targetDay)?.start ?? targetDay
        guard let first = calendar.date(byAdding: .day, value: -7 * (weeks - 1), to: targetWeekStart) else { return [] }
        return (0..<(7 * weeks)).compactMap { offset in
            guard let date = calendar.date(byAdding: .day, value: offset, to: first) else { return nil }
            let day = calendar.startOfDay(for: date)
            return Day(date: day, isPast: day < today, isToday: day == today, isTarget: day == targetDay)
        }
    }

    /// Single-letter weekday headings in the strip's order ("S M T W T F S").
    static func weekdayInitials(calendar: Calendar) -> [String] {
        let symbols = calendar.veryShortStandaloneWeekdaySymbols
        let start = calendar.firstWeekday - 1
        return Array(symbols[start...] + symbols[..<start])
    }
}
