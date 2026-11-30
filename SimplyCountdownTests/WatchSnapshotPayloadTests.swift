//
//  WatchSnapshotPayloadTests.swift
//  SimplyCountdownTests
//

import Foundation
import Testing
@testable import SimplyCountdown

struct WatchSnapshotPayloadTests {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/Los_Angeles")!
        return calendar
    }

    private func date(_ month: Int, _ day: Int, _ hour: Int = 0, year: Int = 2026) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
    }

    private func snapshot(_ title: String, _ target: Date, hasTime: Bool = false) -> CountdownSnapshot {
        CountdownSnapshot(
            id: UUID(), title: title,
            timing: CountdownTiming(targetDate: target, hasTime: hasTime),
            notes: [], dayOfNote: nil, checklist: [], created: date(11, 1)
        )
    }

    @Test func keepsUpcomingAndRecentlyDoneSoonestFirst() {
        let now = date(12, 10, 12)
        let all = [
            snapshot("Beach", date(1, 10, year: 2027)),
            snapshot("Long ago", date(11, 20)),
            snapshot("Yesterday", date(12, 9)),
            snapshot("Ortho", date(12, 12, 9), hasTime: true),
        ]
        let payload = WatchSnapshotPayload.make(from: all, now: now, calendar: calendar)
        #expect(payload.countdowns.map(\.title) == ["Yesterday", "Ortho", "Beach"])
        #expect(payload.generated == now)
    }

    @Test func capsTheCount() {
        let all = (1...40).map { snapshot("Day \($0)", date(12, 10).addingTimeInterval(Double($0) * 86_400)) }
        let payload = WatchSnapshotPayload.make(from: all, now: date(12, 10), calendar: calendar, limit: 30)
        #expect(payload.countdowns.count == 30)
        #expect(payload.countdowns.first?.title == "Day 1")
    }

    @Test func roundTripsThroughData() throws {
        let payload = WatchSnapshotPayload(generated: date(12, 1), countdowns: [.sample])
        #expect(try WatchSnapshotPayload.decode(payload.encoded()) == payload)
    }
}
