//
//  CountdownTimelinePlannerTests.swift
//  SimplyCountdownTests
//

import Foundation
import Testing
@testable import SimplyCountdown

private var calendar: Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "America/Los_Angeles")!
    return calendar
}

private func date(_ year: Int, _ month: Int, _ day: Int, _ hour: Int = 0, _ minute: Int = 0) -> Date {
    calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute))!
}

struct CountdownTimelinePlannerTests {
    @Test func sleepsGetsAnEntryEachMidnight() {
        let timing = CountdownTiming(targetDate: date(2026, 12, 25), hasTime: false)
        let plan = CountdownTimelinePlanner.plan(for: timing, style: .sleeps, now: date(2026, 12, 1, 15), calendar: calendar)
        #expect(plan.entryDates.first == date(2026, 12, 1, 15))
        #expect(plan.entryDates.dropFirst().first == date(2026, 12, 2))
        #expect(plan.entryDates.count == 1 + CountdownTimelinePlanner.midnightsAhead)
        #expect(plan.reloadAfter == plan.entryDates.last)
    }

    @Test func timedSleepsAddsTheDoneMomentOnTheDay() {
        let timing = CountdownTiming(targetDate: date(2026, 12, 2, 9, 30), hasTime: true)
        let plan = CountdownTimelinePlanner.plan(for: timing, style: .sleeps, now: date(2026, 12, 1, 20), calendar: calendar)
        #expect(plan.entryDates == [date(2026, 12, 1, 20), date(2026, 12, 2), date(2026, 12, 2, 9, 30)])
    }

    @Test func sleepsThenTimeStopsAtTheStartOfTheDay() {
        let timing = CountdownTiming(targetDate: date(2026, 12, 4, 9, 30), hasTime: true)
        let plan = CountdownTimelinePlanner.plan(for: timing, style: .sleepsThenTime, now: date(2026, 12, 1, 20), calendar: calendar)
        #expect(plan.entryDates.last == date(2026, 12, 4))
        #expect(plan.reloadAfter == date(2026, 12, 4))
    }

    @Test func timeLeftWithinADayTicksEachMinuteAndEndsOnTarget() {
        let timing = CountdownTiming(targetDate: date(2026, 12, 2, 9, 30), hasTime: true)
        let plan = CountdownTimelinePlanner.plan(for: timing, style: .timeLeft, now: date(2026, 12, 2, 9, 0), calendar: calendar)
        #expect(plan.entryDates[1] == date(2026, 12, 2, 9, 1))
        #expect(plan.entryDates.last == date(2026, 12, 2, 9, 30))
    }

    @Test func timeLeftFarOutTicksHourly() {
        let timing = CountdownTiming(targetDate: date(2026, 12, 10, 9, 30), hasTime: true)
        let plan = CountdownTimelinePlanner.plan(for: timing, style: .timeLeft, now: date(2026, 12, 2, 9, 15), calendar: calendar)
        #expect(plan.entryDates[1] == date(2026, 12, 2, 10))
        #expect(plan.entryDates[2] == date(2026, 12, 2, 11))
    }

    @Test func timeLeftWithSecondsOnlyNeedsTheDoneMoment() {
        let timing = CountdownTiming(targetDate: date(2026, 12, 2, 9, 30), hasTime: true, showSeconds: true)
        let plan = CountdownTimelinePlanner.plan(for: timing, style: .timeLeft, now: date(2026, 12, 2, 9, 0), calendar: calendar)
        #expect(plan.entryDates == [date(2026, 12, 2, 9, 0), date(2026, 12, 2, 9, 30)])
    }

    @Test func timeLeftWithSecondsStillWakesAtMidnight() {
        let timing = CountdownTiming(targetDate: date(2026, 12, 5, 9, 30), hasTime: true, showSeconds: true)
        let plan = CountdownTimelinePlanner.plan(for: timing, style: .timeLeft, now: date(2026, 12, 2, 20), calendar: calendar)
        #expect(plan.entryDates == [date(2026, 12, 2, 20), date(2026, 12, 3)])
        #expect(plan.reloadAfter == date(2026, 12, 3))
    }

    @Test func doneIsOneEntryCheckingBackTomorrow() {
        let timing = CountdownTiming(targetDate: date(2026, 12, 2, 9, 30), hasTime: true)
        let plan = CountdownTimelinePlanner.plan(for: timing, style: .sleeps, now: date(2026, 12, 2, 12), calendar: calendar)
        #expect(plan.entryDates == [date(2026, 12, 2, 12)])
        #expect(plan.reloadAfter == date(2026, 12, 3))
    }
}

struct CountdownProgressTests {
    @Test func dotsFillAsDaysPass() {
        let timing = CountdownTiming(targetDate: date(2026, 12, 11), hasTime: false)
        let dots = CountdownProgress.dots(created: date(2026, 12, 1), timing: timing, now: date(2026, 12, 4, 12), calendar: calendar)
        #expect(dots.total == 10)
        #expect(dots.filled == 3)
    }

    @Test func longWaitsScaleToMaxDots() {
        let timing = CountdownTiming(targetDate: date(2026, 12, 29), hasTime: false)
        let dots = CountdownProgress.dots(created: date(2026, 12, 1), timing: timing, now: date(2026, 12, 15), calendar: calendar)
        #expect(dots.total == 14)
        #expect(dots.filled == 7)
    }

    private func weekCalendar(firstWeekday: Int) -> Calendar {
        var calendar = calendar
        calendar.firstWeekday = firstWeekday
        return calendar
    }

    /// Mon Dec 14 2026 target, today Thu Dec 10.
    @Test func stripIsTwoWholeWeeksEndingWithTheTargetsWeek() {
        let timing = CountdownTiming(targetDate: date(2026, 12, 14), hasTime: false)
        let strip = CountdownProgress.strip(timing: timing, now: date(2026, 12, 10, 8), calendar: weekCalendar(firstWeekday: 1))
        #expect(strip.count == 14)
        #expect(strip.first?.date == date(2026, 12, 6))   // Sunday
        #expect(strip.last?.date == date(2026, 12, 19))   // Saturday
        #expect(strip.first(where: \.isTarget)?.date == date(2026, 12, 14))
        #expect(strip.first(where: \.isToday)?.date == date(2026, 12, 10))
        #expect(strip.filter(\.isPast).count == 4) // Dec 6 to 9
    }

    @Test func stripCanStartOnMonday() {
        let timing = CountdownTiming(targetDate: date(2026, 12, 14), hasTime: false)
        let strip = CountdownProgress.strip(timing: timing, now: date(2026, 12, 10, 8), calendar: weekCalendar(firstWeekday: 2))
        #expect(strip.first?.date == date(2026, 12, 7))   // Monday
        #expect(strip.last?.date == date(2026, 12, 20))   // Sunday
    }

    @Test func weekdayInitialsFollowTheFirstWeekday() {
        var sunday = weekCalendar(firstWeekday: 1)
        sunday.locale = Locale(identifier: "en_US")
        var monday = sunday
        monday.firstWeekday = 2
        #expect(CountdownProgress.weekdayInitials(calendar: sunday) == ["S", "M", "T", "W", "T", "F", "S"])
        #expect(CountdownProgress.weekdayInitials(calendar: monday) == ["M", "T", "W", "T", "F", "S", "S"])
        #expect(WeekStart.monday.applied(to: sunday).firstWeekday == 2)
        #expect(WeekStart.automatic.applied(to: monday).firstWeekday == 2)
    }
}

struct ChecklistWidgetTimingTests {
    private let timing = CountdownTiming(targetDate: date(2026, 12, 14, 9, 30), hasTime: true)

    @Test func alwaysShows() {
        #expect(ChecklistWidgetTiming.always.isShowing(timing: timing, now: date(2026, 11, 1), calendar: calendar))
    }

    @Test func theDayBeforeStartsAtMidnight() {
        let dayBefore = ChecklistWidgetTiming.theDayBefore
        #expect(!dayBefore.isShowing(timing: timing, now: date(2026, 12, 12, 23, 59), calendar: calendar))
        #expect(dayBefore.isShowing(timing: timing, now: date(2026, 12, 13), calendar: calendar))
        #expect(dayBefore.isShowing(timing: timing, now: date(2026, 12, 14, 8), calendar: calendar))
    }

    @Test func onTheDayWaitsForTheDay() {
        #expect(!ChecklistWidgetTiming.onTheDay.isShowing(timing: timing, now: date(2026, 12, 13, 20), calendar: calendar))
        #expect(ChecklistWidgetTiming.onTheDay.isShowing(timing: timing, now: date(2026, 12, 14), calendar: calendar))
    }

    @Test func snapshotHidesTheListUntilThen() throws {
        var snapshot = CountdownSnapshot.sample
        snapshot.timing = timing
        snapshot.checklistWidgetTimingRaw = ChecklistWidgetTiming.theDayBefore.rawValue
        #expect(snapshot.widgetChecklist(now: date(2026, 12, 10), calendar: calendar).isEmpty)
        #expect(snapshot.widgetChecklist(now: date(2026, 12, 13), calendar: calendar) == snapshot.uncheckedItems)
    }

    /// A payload from a build before this field still decodes, as "always".
    @Test func olderSnapshotsDecodeAsAlways() throws {
        var snapshot = CountdownSnapshot.sample
        snapshot.checklistWidgetTimingRaw = nil
        let data = try JSONEncoder().encode(snapshot)
        let decoded = try JSONDecoder().decode(CountdownSnapshot.self, from: data)
        #expect(decoded.checklistWidgetTiming == .always)
    }
}
