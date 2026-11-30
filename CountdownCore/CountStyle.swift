//
//  CountStyle.swift
//  SimplyCountdown
//
//  How a countdown counts. Stored on `Countdown` as `countStyleRaw` (a String, for
//  CloudKit) and used by widgets as their own optional override.
//

import Foundation

nonisolated enum CountStyle: String, CaseIterable, Codable, Sendable, Identifiable {
    /// Defer to the device default (iPhone: sleeps, iPad and watch: time left).
    case auto
    /// Midnights until the day.
    case sleeps
    /// Same number as sleeps, labeled "days".
    case days
    /// Hours and minutes (days too when far out). Timed countdowns only.
    case timeLeft
    /// Sleeps until the day itself, then time left. Timed countdowns only.
    case sleepsThenTime

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .auto: "Auto"
        case .sleeps: "Sleeps"
        case .days: "Days"
        case .timeLeft: "Time left"
        case .sleepsThenTime: "Sleeps, then time"
        }
    }

    /// Only styles that make sense for this kind of countdown. A day-only countdown
    /// has no time to count down to, so the time-based styles are hidden.
    static func options(hasTime: Bool) -> [CountStyle] {
        hasTime ? [.auto, .sleeps, .timeLeft, .sleepsThenTime] : [.auto, .sleeps, .days]
    }

    /// True if this style can be used for the given kind of countdown.
    func isAllowed(hasTime: Bool) -> Bool {
        Self.options(hasTime: hasTime).contains(self)
    }

    /// Switching a timed countdown to day-only while it's on a time-based style
    /// resets it to `auto`. Anything else is kept.
    func normalized(hasTime: Bool) -> CountStyle {
        isAllowed(hasTime: hasTime) ? self : .auto
    }
}
