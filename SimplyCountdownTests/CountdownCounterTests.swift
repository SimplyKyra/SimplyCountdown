//
//  CountdownCounterTests.swift
//  SimplyCountdownTests
//
//  Fixed dates in a fixed time zone. Los Angeles because it has DST:
//  2026-03-08 02:00 springs forward, 2026-11-01 02:00 falls back.
//

import Foundation
import Testing
@testable import SimplyCountdown

private let losAngeles = TimeZone(identifier: "America/Los_Angeles")!

private var calendar: Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = losAngeles
    return calendar
}

private func date(_ year: Int, _ month: Int, _ day: Int, _ hour: Int = 0, _ minute: Int = 0, _ second: Int = 0) -> Date {
    calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute, second: second))!
}

private func timed(_ target: Date, style: CountStyle = .auto, seconds: Bool = false) -> CountdownTiming {
    CountdownTiming(targetDate: target, hasTime: true, countStyle: style, showSeconds: seconds)
}

private func dayOnly(_ target: Date, style: CountStyle = .auto) -> CountdownTiming {
    CountdownTiming(targetDate: target, hasTime: false, countStyle: style)
}

private func read(_ timing: CountdownTiming, _ style: CountStyle, at now: Date) -> CountdownReading {
    CountdownCounter.reading(for: timing, style: style, now: now, calendar: calendar)
}

// MARK: - Sleeps

struct SleepsTests {
    @Test func tomorrowUnder24HoursIsOneSleep() {
        // 9pm tonight to 9am tomorrow: 12 hours, one midnight.
        let reading = read(timed(date(2026, 12, 2, 9)), .sleeps, at: date(2026, 12, 1, 21))
        #expect(reading == .count(1, .sleeps))
        #expect(reading.unitText == "sleep")
    }

    @Test func sameDayBeforeTimeIsToday() {
        let reading = read(timed(date(2026, 12, 2, 15)), .sleeps, at: date(2026, 12, 2, 7))
        #expect(reading == .today)
    }

    @Test func dayOnlyOnTheDayIsTodayAllDay() {
        let target = dayOnly(date(2026, 12, 25))
        #expect(read(target, .sleeps, at: date(2026, 12, 25, 0, 1)) == .today)
        #expect(read(target, .sleeps, at: date(2026, 12, 25, 23, 59)) == .today)
    }

    @Test func daysUsesSameNumberWithDaysLabel() {
        let reading = read(dayOnly(date(2026, 12, 25)), .days, at: date(2026, 12, 20, 18))
        #expect(reading == .count(5, .days))
        #expect(reading.unitText == "days")
    }

    @Test func dayOnlyIgnoresTimeOfDay() {
        // A day-only target stored at 23:00 still counts by day.
        let reading = read(dayOnly(date(2026, 12, 25, 23)), .sleeps, at: date(2026, 12, 24, 1))
        #expect(reading == .count(1, .sleeps))
    }
}

// MARK: - Done

struct DoneTests {
    @Test func timedJustPassedIsDone() {
        let target = timed(date(2026, 12, 2, 9, 30))
        #expect(read(target, .timeLeft, at: date(2026, 12, 2, 9, 30)) == .done)
        #expect(read(target, .sleeps, at: date(2026, 12, 2, 9, 31)) == .done)
    }

    @Test func timedOneSecondBeforeIsNotDone() {
        let reading = read(timed(date(2026, 12, 2, 9, 30)), .timeLeft, at: date(2026, 12, 2, 9, 29, 59))
        #expect(reading != .done)
    }

    @Test func dayOnlyIsDoneTheNextDay() {
        let target = dayOnly(date(2026, 12, 25))
        #expect(read(target, .sleeps, at: date(2026, 12, 26, 0, 0)) == .done)
        #expect(read(target, .sleeps, at: date(2026, 12, 25, 23, 59, 59)) == .today)
    }

    @Test func doneText() {
        #expect(CountdownReading.done.unitText == "Done · nice work")
        #expect(CountdownReading.done.numberText == nil)
    }
}

// MARK: - Time left

struct TimeLeftTests {
    @Test func hoursAndMinutes() {
        let reading = read(timed(date(2026, 12, 2, 15, 45)), .timeLeft, at: date(2026, 12, 2, 11, 30))
        guard case .timeLeft(let left) = reading else { Issue.record("Expected time left"); return }
        #expect(left.days == nil)
        #expect(left.hours == 4)
        #expect(left.minutes == 15)
        #expect(left.seconds == nil)
        #expect(left.compactText == "4h 15m")
    }

    @Test func includesDaysWhenFarOut() {
        let reading = read(timed(date(2026, 12, 5, 12)), .timeLeft, at: date(2026, 12, 2, 8))
        guard case .timeLeft(let left) = reading else { Issue.record("Expected time left"); return }
        #expect(left.days == 3)
        #expect(left.hours == 4)
        #expect(left.compactText == "3d 4h")
    }

    @Test func roundsUpToWholeMinuteWithoutSeconds() {
        let reading = read(timed(date(2026, 12, 2, 9, 30)), .timeLeft, at: date(2026, 12, 2, 9, 29, 30))
        guard case .timeLeft(let left) = reading else { Issue.record("Expected time left"); return }
        #expect(left.minutes == 1)
        #expect(left.compactText == "1m")
    }

    @Test func showsSecondsOnlyWhenOn() {
        let reading = read(timed(date(2026, 12, 2, 9, 30), seconds: true), .timeLeft, at: date(2026, 12, 2, 9, 19, 55))
        guard case .timeLeft(let left) = reading else { Issue.record("Expected time left"); return }
        #expect(left.minutes == 10)
        #expect(left.seconds == 5)
        #expect(left.compactText == "10m 5s")
    }

    @Test func timeLeftOnDayOnlyFallsBackToSleeps() {
        // Guarded even if a caller passes a time style for a day-only countdown.
        let reading = read(dayOnly(date(2026, 12, 25)), .timeLeft, at: date(2026, 12, 23, 12))
        #expect(reading == .count(2, .sleeps))
    }
}

// MARK: - Sleeps, then time

struct SleepsThenTimeTests {
    @Test func countsSleepsBeforeTheDay() {
        let reading = read(timed(date(2026, 12, 4, 9, 30)), .sleepsThenTime, at: date(2026, 12, 2, 20))
        #expect(reading == .count(2, .sleeps))
    }

    @Test func switchesToTimeLeftOnTheDay() {
        let reading = read(timed(date(2026, 12, 4, 9, 30)), .sleepsThenTime, at: date(2026, 12, 4, 0, 0))
        guard case .timeLeft(let left) = reading else { Issue.record("Expected time left"); return }
        #expect(left.hours == 9)
        #expect(left.minutes == 30)
    }
}

// MARK: - DST

struct DaylightSavingTests {
    @Test func sleepsAcrossSpringForward() {
        let reading = read(dayOnly(date(2026, 3, 9)), .sleeps, at: date(2026, 3, 7, 22))
        #expect(reading == .count(2, .sleeps))
    }

    @Test func sleepsAcrossFallBack() {
        let reading = read(dayOnly(date(2026, 11, 2)), .sleeps, at: date(2026, 10, 31, 23, 30))
        #expect(reading == .count(2, .sleeps))
    }

    @Test func timeLeftAcrossSpringForwardIsWallClock() {
        // 1:00 to 12:00 on 8 March is 11 hours on the clock but only 10 real hours.
        // Wall-clock components give what the clock will say: 10h, since 2:00 is skipped.
        let reading = read(timed(date(2026, 3, 8, 12)), .timeLeft, at: date(2026, 3, 8, 1))
        guard case .timeLeft(let left) = reading else { Issue.record("Expected time left"); return }
        #expect(left.hours == 10)
        #expect(left.minutes == 0)
    }

    @Test func sameTimeTomorrowAcrossDSTIsOneDay() {
        // 23 real hours, but "same time tomorrow" should read as 1 day, not 23h.
        let reading = read(timed(date(2026, 3, 8, 12)), .timeLeft, at: date(2026, 3, 7, 12))
        guard case .timeLeft(let left) = reading else { Issue.record("Expected time left"); return }
        #expect(left.days == 1)
        #expect(left.hours == 0)
    }

    @Test func nextMidnightAfterSpringForwardDay() {
        let next = CountdownCounter.nextTransition(after: date(2026, 3, 8, 12), for: dayOnly(date(2026, 3, 20)), calendar: calendar)
        #expect(next == date(2026, 3, 9))
    }
}

// MARK: - Resolution

struct ResolutionTests {
    @Test func widgetSettingWins() {
        let timing = timed(date(2026, 12, 4), style: .sleeps)
        let style = CountdownCounter.resolvedStyle(for: timing, widgetStyle: .timeLeft, deviceDefaults: .iPhone)
        #expect(style == .timeLeft)
    }

    @Test func countdownStyleBeatsDeviceDefault() {
        let timing = timed(date(2026, 12, 4), style: .sleepsThenTime)
        #expect(CountdownCounter.resolvedStyle(for: timing, widgetStyle: .auto, deviceDefaults: .iPad) == .sleepsThenTime)
        #expect(CountdownCounter.resolvedStyle(for: timing, widgetStyle: nil, deviceDefaults: .iPad) == .sleepsThenTime)
    }

    @Test func autoUsesDeviceDefault() {
        let timing = timed(date(2026, 12, 4))
        #expect(CountdownCounter.resolvedStyle(for: timing, deviceDefaults: .iPhone) == .sleeps)
        #expect(CountdownCounter.resolvedStyle(for: timing, deviceDefaults: .iPad) == .timeLeft)
        #expect(CountdownCounter.resolvedStyle(for: timing, deviceDefaults: .watch) == .timeLeft)
    }

    @Test func dayOnlyNeverResolvesToATimeStyle() {
        let timing = dayOnly(date(2026, 12, 25))
        // iPad's timed default is time left, but day-only uses its own slot.
        #expect(CountdownCounter.resolvedStyle(for: timing, deviceDefaults: .iPad) == .days)
        // A widget set to time left skips to the next level instead.
        #expect(CountdownCounter.resolvedStyle(for: timing, widgetStyle: .timeLeft, deviceDefaults: .iPhone) == .sleeps)
    }

    @Test func badStoredDefaultsAreSanitized() {
        let bad = DeviceCountDefaults(timed: .auto, dayOnly: .timeLeft)
        #expect(CountdownCounter.resolvedStyle(for: timed(date(2026, 12, 4)), deviceDefaults: bad) == .sleeps)
        #expect(CountdownCounter.resolvedStyle(for: dayOnly(date(2026, 12, 4)), deviceDefaults: bad) == .sleeps)
    }
}

// MARK: - Timeline transitions

struct TransitionTests {
    @Test func nextMidnightForSleeps() {
        let next = CountdownCounter.nextTransition(after: date(2026, 12, 2, 15), for: dayOnly(date(2026, 12, 10)), calendar: calendar)
        #expect(next == date(2026, 12, 3))
    }

    @Test func targetTimeWhenSoonerThanMidnight() {
        let next = CountdownCounter.nextTransition(after: date(2026, 12, 2, 8), for: timed(date(2026, 12, 2, 9, 30)), calendar: calendar)
        #expect(next == date(2026, 12, 2, 9, 30))
    }
}

// MARK: - Notes

struct NoteRotationTests {
    let notes = ["You've got this", "Grandma's pancakes", "Soft foods are ready"]
    let target = dayOnly(date(2026, 12, 25))

    @Test func rotatesOneNotePerDayThroughWholeList() {
        let seen = (1...3).compactMap { day in
            CountdownCounter.note(notes: notes, dayOfNote: nil, timing: target, now: date(2026, 12, day, 10), calendar: calendar)
        }
        #expect(Set(seen) == Set(notes))
    }

    @Test func sameNoteAllDay() {
        let morning = CountdownCounter.note(notes: notes, dayOfNote: nil, timing: target, now: date(2026, 12, 10, 0, 1), calendar: calendar)
        let night = CountdownCounter.note(notes: notes, dayOfNote: nil, timing: target, now: date(2026, 12, 10, 23, 59), calendar: calendar)
        #expect(morning == night)
    }

    @Test func dayOfNoteTakesOverOnTheDay() {
        let note = CountdownCounter.note(notes: notes, dayOfNote: "Today's the day", timing: target, now: date(2026, 12, 25, 8), calendar: calendar)
        #expect(note == "Today's the day")
    }

    @Test func blankDayOfNoteFallsBackToRotation() {
        let note = CountdownCounter.note(notes: notes, dayOfNote: "  ", timing: target, now: date(2026, 12, 25, 8), calendar: calendar)
        #expect(note.map(notes.contains) == true)
    }

    @Test func noNotesIsNil() {
        #expect(CountdownCounter.note(notes: [], dayOfNote: nil, timing: target, now: date(2026, 12, 1), calendar: calendar) == nil)
    }
}
