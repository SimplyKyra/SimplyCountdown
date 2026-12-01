//
//  CountdownDraft.swift
//  SimplyCountdown
//
//  Edits happen on this copy. Nothing touches the store until Save (house rule:
//  no auto-save), and Cancel just drops the draft.
//

import Foundation
import SwiftData

struct CountdownDraft: Equatable {
    struct NoteLine: Identifiable, Equatable {
        let id: UUID
        var text: String
        /// The saved note this line came from, if any.
        var sourceID: PersistentIdentifier?

        init(text: String = "", sourceID: PersistentIdentifier? = nil) {
            self.id = UUID()
            self.text = text
            self.sourceID = sourceID
        }
    }

    struct ChecklistLine: Identifiable, Equatable {
        let id: UUID
        var text: String
        var isDone: Bool
        var sourceID: PersistentIdentifier?

        init(text: String = "", isDone: Bool = false, sourceID: PersistentIdentifier? = nil) {
            self.id = UUID()
            self.text = text
            self.isDone = isDone
            self.sourceID = sourceID
        }
    }

    var title: String = ""
    var targetDate: Date
    var hasTime: Bool = false
    var countStyle: CountStyle = .auto
    var showSeconds: Bool = false
    var dayOfNote: String = ""
    var notes: [NoteLine] = []
    var checklist: [ChecklistLine] = []
    var checklistWidgetTiming: ChecklistWidgetTiming = .always
    var calendarEventIdentifier: String? = nil
    var calendarLastKnownDate: Date? = nil

    // MARK: Init

    /// A blank new countdown: tomorrow, just the day.
    static func blank(now: Date = .now, calendar: Calendar = .current) -> CountdownDraft {
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: now)) ?? now
        return CountdownDraft(targetDate: tomorrow)
    }

    init(targetDate: Date) {
        self.targetDate = targetDate
    }

    init(from countdown: Countdown) {
        title = countdown.title
        targetDate = countdown.targetDate
        hasTime = countdown.hasTime
        countStyle = countdown.countStyle
        showSeconds = countdown.showSeconds
        dayOfNote = countdown.dayOfNote ?? ""
        notes = countdown.sortedNotes.map { NoteLine(text: $0.text, sourceID: $0.persistentModelID) }
        checklist = countdown.sortedChecklistItems.map {
            ChecklistLine(text: $0.text, isDone: $0.isDone, sourceID: $0.persistentModelID)
        }
        checklistWidgetTiming = countdown.checklistWidgetTiming
        calendarEventIdentifier = countdown.calendarEventIdentifier
        calendarLastKnownDate = countdown.calendarLastKnownDate
    }

    // MARK: Validation

    var trimmedTitle: String {
        title.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var canSave: Bool {
        !trimmedTitle.isEmpty
    }

    /// Call when the day-only/timed switch flips. Drops a time-based style that no
    /// longer fits.
    mutating func hasTimeChanged(calendar: Calendar = .current) {
        countStyle = countStyle.normalized(hasTime: hasTime)
        // Day-only dates sit at midnight; "exact time" at midnight would already be
        // done by breakfast. Start somewhere sensible instead.
        if hasTime, targetDate == calendar.startOfDay(for: targetDate) {
            targetDate = calendar.date(bySettingHour: 9, minute: 0, second: 0, of: targetDate) ?? targetDate
        }
    }

    // MARK: Comparing

    /// Compares content only. Line IDs are fresh UUIDs each time a draft is built, so
    /// they're ignored.
    func hasChanges(comparedTo countdown: Countdown) -> Bool {
        !contentEquals(CountdownDraft(from: countdown))
    }

    func contentEquals(_ other: CountdownDraft) -> Bool {
        title == other.title
            && targetDate == other.targetDate
            && hasTime == other.hasTime
            && countStyle == other.countStyle
            && showSeconds == other.showSeconds
            && dayOfNote == other.dayOfNote
            && notes.map(\.text) == other.notes.map(\.text)
            && checklist.map(\.text) == other.checklist.map(\.text)
            && checklist.map(\.isDone) == other.checklist.map(\.isDone)
            && checklistWidgetTiming == other.checklistWidgetTiming
            && calendarEventIdentifier == other.calendarEventIdentifier
            && calendarLastKnownDate == other.calendarLastKnownDate
    }

    // MARK: Saving

    /// Writes the draft into `countdown`, inserting, updating and deleting notes and
    /// checklist items to match. Blank lines are dropped. Doesn't call `save()`;
    /// AddView and EditView do that.
    func apply(to countdown: Countdown, in context: ModelContext, now: Date = .now, calendar: Calendar = .current) {
        countdown.title = trimmedTitle
        countdown.hasTime = hasTime
        // A day-only countdown is stored at the start of its day, so every device and
        // the watch snapshot agree on which day it is.
        countdown.targetDate = hasTime ? targetDate : calendar.startOfDay(for: targetDate)
        countdown.countStyle = countStyle.normalized(hasTime: hasTime)
        countdown.showSeconds = showSeconds
        let trimmedDayOf = dayOfNote.trimmingCharacters(in: .whitespacesAndNewlines)
        countdown.dayOfNote = trimmedDayOf.isEmpty ? nil : trimmedDayOf
        countdown.checklistWidgetTiming = checklistWidgetTiming
        countdown.calendarEventIdentifier = calendarEventIdentifier
        countdown.calendarLastKnownDate = calendarLastKnownDate
        countdown.lastUpdated = now

        applyNotes(to: countdown, in: context, now: now)
        applyChecklist(to: countdown, in: context, now: now)
    }

    private func applyNotes(to countdown: Countdown, in context: ModelContext, now: Date) {
        let existing = Dictionary(uniqueKeysWithValues: (countdown.notes ?? []).map { ($0.persistentModelID, $0) })
        let kept = notes
            .map { ($0, $0.text.trimmingCharacters(in: .whitespacesAndNewlines)) }
            .filter { !$0.1.isEmpty }
        var keptIDs = Set<PersistentIdentifier>()

        for (order, (line, text)) in kept.enumerated() {
            if let sourceID = line.sourceID, let note = existing[sourceID] {
                keptIDs.insert(sourceID)
                if note.text != text || note.sortOrder != order {
                    note.text = text
                    note.sortOrder = order
                    note.lastUpdated = now
                }
            } else {
                let note = CountdownNote(text: text, sortOrder: order)
                context.insert(note)
                note.countdown = countdown
            }
        }
        for (id, note) in existing where !keptIDs.contains(id) {
            context.delete(note)
        }
    }

    private func applyChecklist(to countdown: Countdown, in context: ModelContext, now: Date) {
        let existing = Dictionary(uniqueKeysWithValues: (countdown.checklistItems ?? []).map { ($0.persistentModelID, $0) })
        let kept = checklist
            .map { ($0, $0.text.trimmingCharacters(in: .whitespacesAndNewlines)) }
            .filter { !$0.1.isEmpty }
        var keptIDs = Set<PersistentIdentifier>()

        for (order, (line, text)) in kept.enumerated() {
            if let sourceID = line.sourceID, let item = existing[sourceID] {
                keptIDs.insert(sourceID)
                if item.text != text || item.sortOrder != order || item.isDone != line.isDone {
                    item.text = text
                    item.sortOrder = order
                    item.isDone = line.isDone
                    item.lastUpdated = now
                }
            } else {
                let item = ChecklistItem(text: text, isDone: line.isDone, sortOrder: order)
                context.insert(item)
                item.countdown = countdown
            }
        }
        for (id, item) in existing where !keptIDs.contains(id) {
            context.delete(item)
        }
    }
}
