//
//  CountdownCounter.swift
//  SimplyCountdown
//
//  The core counting logic. Pure: no SwiftData, no clock, no locale state. Everything
//  it needs comes in as values (`now`, a calendar whose `timeZone` is the one to count
//  in), so the app, both widget extensions and the watch all count the same way and
//  the tests can pin every edge.
//

import Foundation

// MARK: - Inputs

/// The parts of a countdown that decide how it counts. Built from a `Countdown` on
/// iPhone/iPad and from the snapshot on the watch.
nonisolated struct CountdownTiming: Codable, Hashable, Sendable {
    var targetDate: Date
    /// False means "just the day": the time part of `targetDate` is ignored.
    var hasTime: Bool
    var countStyle: CountStyle
    var showSeconds: Bool

    init(targetDate: Date, hasTime: Bool, countStyle: CountStyle = .auto, showSeconds: Bool = false) {
        self.targetDate = targetDate
        self.hasTime = hasTime
        self.countStyle = countStyle
        self.showSeconds = showSeconds
    }
}

/// What `auto` means on this device. Stored per device and never synced.
///
/// Two slots rather than one: a day-only countdown has no time to count to, so it
/// needs its own fallback (sleeps or days) even when this device prefers time left.
nonisolated struct DeviceCountDefaults: Codable, Hashable, Sendable {
    /// Used for timed countdowns. Any style except `auto`.
    var timed: CountStyle
    /// Used for day-only countdowns. `sleeps` or `days`.
    var dayOnly: CountStyle

    static let iPhone = DeviceCountDefaults(timed: .sleeps, dayOnly: .sleeps)
    static let iPad = DeviceCountDefaults(timed: .timeLeft, dayOnly: .days)
    static let watch = DeviceCountDefaults(timed: .timeLeft, dayOnly: .days)

    /// Guards against a bad stored value: neither slot may be `auto`, and the
    /// day-only slot can't be a time-based style.
    var sanitized: DeviceCountDefaults {
        DeviceCountDefaults(
            timed: timed == .auto ? .sleeps : timed,
            dayOnly: (dayOnly == .days) ? .days : .sleeps
        )
    }
}

// MARK: - Output

nonisolated enum CountUnit: String, Codable, Hashable, Sendable {
    case sleeps
    case days
}

nonisolated struct TimeLeft: Hashable, Sendable {
    /// Only set when at least one whole day remains.
    var days: Int?
    var hours: Int
    var minutes: Int
    /// Only set when the countdown shows seconds.
    var seconds: Int?
    /// The moment being counted to, for `Text(date, style:)` in widgets.
    var until: Date
}

nonisolated enum CountdownReading: Hashable, Sendable {
    /// "3 sleeps", "12 days". Never zero: zero is `.today`.
    case count(Int, CountUnit)
    /// On the day itself, before it's over.
    case today
    /// Hours and minutes (and days when far out).
    case timeLeft(TimeLeft)
    /// The target has passed. Calm, no confetti.
    case done
}

// MARK: - Logic

nonisolated enum CountdownCounter {

    // MARK: Resolution

    /// Which style to use, never `auto`. Order: the widget's own setting, then the
    /// countdown's style, then the device default. A level is skipped when it's
    /// `auto` or doesn't fit the countdown (a widget set to "time left" showing a
    /// day-only countdown falls through rather than showing nonsense).
    static func resolvedStyle(
        for timing: CountdownTiming,
        widgetStyle: CountStyle? = nil,
        deviceDefaults: DeviceCountDefaults
    ) -> CountStyle {
        for candidate in [widgetStyle, timing.countStyle] {
            if let candidate, candidate != .auto, candidate.isAllowed(hasTime: timing.hasTime) {
                return candidate
            }
        }
        let defaults = deviceDefaults.sanitized
        return timing.hasTime ? defaults.timed : defaults.dayOnly
    }

    /// What to show right now, resolving the style first.
    static func reading(
        for timing: CountdownTiming,
        widgetStyle: CountStyle? = nil,
        deviceDefaults: DeviceCountDefaults,
        now: Date,
        calendar: Calendar
    ) -> CountdownReading {
        let style = resolvedStyle(for: timing, widgetStyle: widgetStyle, deviceDefaults: deviceDefaults)
        return reading(for: timing, style: style, now: now, calendar: calendar)
    }

    /// What to show right now for an already-resolved style.
    static func reading(
        for timing: CountdownTiming,
        style: CountStyle,
        now: Date,
        calendar: Calendar
    ) -> CountdownReading {
        if isDone(timing, now: now, calendar: calendar) {
            return .done
        }

        let sleepsLeft = sleeps(from: now, to: timing.targetDate, calendar: calendar)

        switch style {
        case .sleeps, .auto:
            return sleepsLeft > 0 ? .count(sleepsLeft, .sleeps) : .today
        case .days:
            return sleepsLeft > 0 ? .count(sleepsLeft, .days) : .today
        case .timeLeft:
            guard timing.hasTime else {
                return sleepsLeft > 0 ? .count(sleepsLeft, .sleeps) : .today
            }
            return .timeLeft(timeLeft(from: now, to: timing.targetDate, showSeconds: timing.showSeconds, calendar: calendar))
        case .sleepsThenTime:
            guard timing.hasTime, sleepsLeft == 0 else {
                return sleepsLeft > 0 ? .count(sleepsLeft, .sleeps) : .today
            }
            return .timeLeft(timeLeft(from: now, to: timing.targetDate, showSeconds: timing.showSeconds, calendar: calendar))
        }
    }

    // MARK: Building blocks

    /// Midnights between now and the target day: calendar days between the start of
    /// today and the start of the target day. Tomorrow is 1 sleep even when it's
    /// under 24 hours away. Never negative.
    static func sleeps(from now: Date, to target: Date, calendar: Calendar) -> Int {
        let today = calendar.startOfDay(for: now)
        let targetDay = calendar.startOfDay(for: target)
        let days = calendar.dateComponents([.day], from: today, to: targetDay).day ?? 0
        return max(days, 0)
    }

    /// A timed countdown is done once its moment passes. A day-only one is done once
    /// its whole day has passed.
    static func isDone(_ timing: CountdownTiming, now: Date, calendar: Calendar) -> Bool {
        if timing.hasTime {
            return now >= timing.targetDate
        }
        return calendar.startOfDay(for: now) > calendar.startOfDay(for: timing.targetDate)
    }

    /// Wall-clock time left, so "tomorrow at the same time" reads as 1 day even across
    /// a daylight saving change. Without seconds, rounds up to the next whole minute so
    /// 30 seconds left reads "1m", not "0m".
    static func timeLeft(from now: Date, to target: Date, showSeconds: Bool, calendar: Calendar) -> TimeLeft {
        var start = now
        if !showSeconds {
            let interval = target.timeIntervalSince(now)
            let wholeMinutes = (interval / 60).rounded(.up)
            start = target.addingTimeInterval(-wholeMinutes * 60)
        }
        let parts = calendar.dateComponents([.day, .hour, .minute, .second], from: start, to: target)
        let days = max(parts.day ?? 0, 0)
        return TimeLeft(
            days: days > 0 ? days : nil,
            hours: max(parts.hour ?? 0, 0),
            minutes: max(parts.minute ?? 0, 0),
            seconds: showSeconds ? max(parts.second ?? 0, 0) : nil,
            until: target
        )
    }

    /// The next moment the reading changes in a way a sleeps/days timeline cares about:
    /// the next midnight, or the target itself if it's sooner (a timed countdown turns
    /// to done mid-day). Time-left widgets tick on their own with `Text(date, style:)`
    /// and only need this for the switch to done.
    static func nextTransition(after now: Date, for timing: CountdownTiming, calendar: Calendar) -> Date {
        let today = calendar.startOfDay(for: now)
        let nextMidnight = calendar.date(byAdding: .day, value: 1, to: today) ?? now.addingTimeInterval(86_400)
        if timing.hasTime, timing.targetDate > now, timing.targetDate < nextMidnight {
            return timing.targetDate
        }
        return nextMidnight
    }

    // MARK: Notes

    /// The note for the day. On the day itself the day-of note takes over (if set).
    /// Otherwise one note per day, stepping through the list by calendar day, so every
    /// note gets its turn and a long list never sticks on the first few.
    static func note(
        notes: [String],
        dayOfNote: String?,
        timing: CountdownTiming,
        now: Date,
        calendar: Calendar
    ) -> String? {
        let isTheDay = calendar.isDate(now, inSameDayAs: timing.targetDate)
        if isTheDay, let dayOfNote, !dayOfNote.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return dayOfNote
        }
        let usable = notes.filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        guard !usable.isEmpty else { return nil }
        // Whole calendar days since a fixed reference. (`ordinality(of: .day, in: .era)`
        // isn't stable across a single day in every time zone, so it isn't used.)
        let reference = calendar.startOfDay(for: Date(timeIntervalSinceReferenceDate: 0))
        let dayNumber = calendar.dateComponents([.day], from: reference, to: calendar.startOfDay(for: now)).day ?? 0
        return usable[((dayNumber % usable.count) + usable.count) % usable.count]
    }
}

// MARK: - Text

nonisolated extension CountdownReading {
    /// The big number, or nil when the reading is words ("Today", "Done").
    var numberText: String? {
        switch self {
        case .count(let value, _): value.formatted()
        case .timeLeft(let left): left.compactText
        case .today, .done: nil
        }
    }

    /// The small label under the number. Views uppercase it.
    var unitText: String {
        switch self {
        case .count(let value, .sleeps): value == 1 ? "sleep" : "sleeps"
        case .count(let value, .days): value == 1 ? "day" : "days"
        case .timeLeft: "to go"
        case .today: "Today"
        case .done: "Done · nice work"
        }
    }
}

nonisolated extension TimeLeft {
    /// "3d 4h", "4h 10m", "10m", or "10m 5s" with seconds on.
    var compactText: String {
        if let days {
            return "\(days)d \(hours)h"
        }
        var text = hours > 0 ? "\(hours)h \(minutes)m" : "\(minutes)m"
        if let seconds {
            text += " \(seconds)s"
        }
        return text
    }
}
