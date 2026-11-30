//
//  SimplyCountdownTests.swift
//  SimplyCountdownTests
//
//  Created by Kyra Delaney on 11/30/26.
//

import Foundation
import SwiftData
import Testing
@testable import SimplyCountdown

struct CountStyleTests {
    @Test func dayOnlyOptionsHideTimeStyles() {
        #expect(CountStyle.options(hasTime: false) == [.auto, .sleeps, .days])
    }

    @Test func timedOptionsIncludeTimeStyles() {
        #expect(CountStyle.options(hasTime: true) == [.auto, .sleeps, .timeLeft, .sleepsThenTime])
    }

    @Test(arguments: [CountStyle.timeLeft, .sleepsThenTime])
    func switchingToDayOnlyResetsTimeStylesToAuto(style: CountStyle) {
        #expect(style.normalized(hasTime: false) == .auto)
    }

    @Test(arguments: [CountStyle.auto, .sleeps])
    func switchingToDayOnlyKeepsSharedStyles(style: CountStyle) {
        #expect(style.normalized(hasTime: false) == style)
    }

    @Test func unknownRawValueFallsBackToAuto() {
        let countdown = Countdown(title: "Test")
        countdown.countStyleRaw = "somethingFromTheFuture"
        #expect(countdown.countStyle == .auto)
    }
}

@MainActor
struct CountdownModelTests {
    @Test func initNormalizesStyleForDayOnly() {
        let countdown = Countdown(title: "Birthday", hasTime: false, countStyle: .timeLeft)
        #expect(countdown.countStyle == .auto)
    }

    @Test func newCountdownHasStableWidgetID() {
        let countdown = Countdown(title: "Ortho")
        #expect(countdown.widgetUUID != nil)
        #expect(countdown.widgetIDPerm == countdown.widgetIDPerm)
    }

    @Test func sortedAccessorsFollowSortOrder() throws {
        let container = try SharedModelContainer.inMemory()
        let context = container.mainContext
        let countdown = Countdown(title: "Ortho")
        context.insert(countdown)
        for (order, text) in [(2, "c"), (0, "a"), (1, "b")] {
            let item = ChecklistItem(text: text, sortOrder: order)
            context.insert(item)
            item.countdown = countdown
        }
        #expect(countdown.sortedChecklistItems.map(\.text) == ["a", "b", "c"])
    }

    @Test func deletingCountdownDeletesItsNotesAndItems() throws {
        let container = try SharedModelContainer.inMemory()
        let context = container.mainContext
        let countdown = Countdown(title: "Ortho")
        context.insert(countdown)
        let note = CountdownNote(text: "You've got this")
        let item = ChecklistItem(text: "Pack a book")
        context.insert(note)
        context.insert(item)
        note.countdown = countdown
        item.countdown = countdown
        try context.save()

        context.delete(countdown)
        try context.save()

        #expect(try context.fetchCount(FetchDescriptor<CountdownNote>()) == 0)
        #expect(try context.fetchCount(FetchDescriptor<ChecklistItem>()) == 0)
    }
}
