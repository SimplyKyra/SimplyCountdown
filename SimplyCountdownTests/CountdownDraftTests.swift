//
//  CountdownDraftTests.swift
//  SimplyCountdownTests
//

import Foundation
import SwiftData
import SwiftUI
import Testing
@testable import SimplyCountdown

@MainActor
struct CountdownDraftTests {
    /// Held for the whole test: a ModelContext traps if its container is freed first.
    private let container: ModelContainer

    init() throws {
        container = try SharedModelContainer.inMemory()
    }

    private func makeContext() -> ModelContext {
        container.mainContext
    }

    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/Los_Angeles")!
        return calendar
    }

    @Test func applyCreatesNotesAndItemsInOrderAndDropsBlanks() throws {
        let context = makeContext()
        var draft = CountdownDraft.blank()
        draft.title = "  Ortho  "
        draft.notes = [.init(text: "You've got this"), .init(text: "   "), .init(text: "Pancakes")]
        draft.checklist = [.init(text: "Pack a book"), .init(text: "Comfy outfit", isDone: true)]

        let countdown = Countdown()
        context.insert(countdown)
        draft.apply(to: countdown, in: context)
        try context.save()

        #expect(countdown.title == "Ortho")
        #expect(countdown.sortedNotes.map(\.text) == ["You've got this", "Pancakes"])
        #expect(countdown.sortedNotes.map(\.sortOrder) == [0, 1])
        #expect(countdown.sortedChecklistItems.map(\.text) == ["Pack a book", "Comfy outfit"])
        #expect(countdown.sortedChecklistItems.map(\.isDone) == [false, true])
    }

    @Test func applyUpdatesReordersAndDeletesExistingLines() throws {
        let context = makeContext()
        let countdown = Countdown(title: "Ortho")
        context.insert(countdown)
        var first = CountdownDraft(from: countdown)
        first.checklist = [.init(text: "A"), .init(text: "B"), .init(text: "C")]
        first.apply(to: countdown, in: context)
        try context.save()

        var second = CountdownDraft(from: countdown)
        // Drop B, rename C, move C first.
        second.checklist.remove(at: 1)
        second.checklist[1].text = "C2"
        second.checklist.move(fromOffsets: [1], toOffset: 0)
        second.apply(to: countdown, in: context)
        try context.save()

        #expect(countdown.sortedChecklistItems.map(\.text) == ["C2", "A"])
        #expect(try context.fetchCount(FetchDescriptor<ChecklistItem>()) == 2)
    }

    @Test func dayOnlyIsStoredAtStartOfDay() throws {
        let context = makeContext()
        var draft = CountdownDraft.blank()
        draft.title = "Birthday"
        draft.hasTime = false
        draft.targetDate = calendar.date(from: DateComponents(year: 2026, month: 12, day: 25, hour: 15))!
        let countdown = Countdown()
        context.insert(countdown)
        draft.apply(to: countdown, in: context, calendar: calendar)

        #expect(countdown.targetDate == calendar.date(from: DateComponents(year: 2026, month: 12, day: 25)))
    }

    @Test func switchingToDayOnlyResetsTimeStyle() {
        var draft = CountdownDraft.blank()
        draft.hasTime = true
        draft.countStyle = .sleepsThenTime
        draft.hasTime = false
        draft.hasTimeChanged()
        #expect(draft.countStyle == .auto)
    }

    @Test func switchingToExactTimeFromMidnightStartsAtNine() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/Los_Angeles")!
        var draft = CountdownDraft.blank()
        draft.targetDate = calendar.date(from: DateComponents(year: 2026, month: 12, day: 3))!
        draft.hasTime = true
        draft.hasTimeChanged(calendar: calendar)
        #expect(draft.targetDate == calendar.date(from: DateComponents(year: 2026, month: 12, day: 3, hour: 9)))

        // A real time is left alone.
        draft.targetDate = calendar.date(from: DateComponents(year: 2026, month: 12, day: 3, hour: 17))!
        draft.hasTimeChanged(calendar: calendar)
        #expect(draft.targetDate == calendar.date(from: DateComponents(year: 2026, month: 12, day: 3, hour: 17)))
    }

    @Test func freshDraftHasNoChangesAndEditsAreNoticed() throws {
        let context = makeContext()
        let countdown = Countdown(title: "Ortho")
        context.insert(countdown)
        let note = CountdownNote(text: "You've got this")
        context.insert(note)
        note.countdown = countdown

        var draft = CountdownDraft(from: countdown)
        #expect(!draft.hasChanges(comparedTo: countdown))
        draft.notes[0].text = "You've totally got this"
        #expect(draft.hasChanges(comparedTo: countdown))
    }

    @Test func applyBumpsLastUpdated() throws {
        let context = makeContext()
        let countdown = Countdown(title: "Ortho")
        context.insert(countdown)
        let later = Date.now.addingTimeInterval(3_600)
        CountdownDraft(from: countdown).apply(to: countdown, in: context, now: later)
        #expect(countdown.lastUpdated == later)
    }

    @Test func blankTitleCantSave() {
        var draft = CountdownDraft.blank()
        draft.title = "   "
        #expect(!draft.canSave)
    }
}
