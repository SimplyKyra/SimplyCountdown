//
//  CountdownSnapshot.swift
//  SimplyCountdown
//
//  A plain-value copy of one countdown: everything a widget needs to draw it.
//  Built from SwiftData on iPhone/iPad; step 7 sends these to the watch too, which
//  is why it lives in CountdownCore and is Codable.
//

import Foundation

nonisolated struct CountdownSnapshot: Codable, Hashable, Sendable, Identifiable {
    nonisolated struct ChecklistLine: Codable, Hashable, Sendable, Identifiable {
        var id: UUID
        var text: String
        var isDone: Bool
    }

    var id: UUID
    var title: String
    var timing: CountdownTiming
    var notes: [String]
    var dayOfNote: String?
    var checklist: [ChecklistLine]
    /// When the countdown was made: the start of the "days passing" dots.
    var created: Date
    /// `ChecklistWidgetTiming` raw value. Optional so a payload from an older build
    /// still decodes (missing means always).
    var checklistWidgetTimingRaw: Int? = nil

    var checklistWidgetTiming: ChecklistWidgetTiming {
        checklistWidgetTimingRaw.flatMap(ChecklistWidgetTiming.init(rawValue:)) ?? .always
    }

    /// The unchecked items the large widget should show at `now`: none until the
    /// countdown's chosen day.
    func widgetChecklist(now: Date, calendar: Calendar) -> [ChecklistLine] {
        checklistWidgetTiming.isShowing(timing: timing, now: now, calendar: calendar) ? uncheckedItems : []
    }

    /// Unchecked items first in list order, for the large widget.
    var uncheckedItems: [ChecklistLine] {
        checklist.filter { !$0.isDone }
    }

    static let sample = CountdownSnapshot(
        id: UUID(uuidString: "00000000-0000-0000-0000-000000000001")!,
        title: "Ortho",
        timing: CountdownTiming(
            targetDate: Calendar.current.date(byAdding: .day, value: 3, to: Calendar.current.startOfDay(for: .now))?
                .addingTimeInterval(9.5 * 3600) ?? .now,
            hasTime: true
        ),
        notes: ["You've got this", "Grandma's pancakes"],
        dayOfNote: "Pancakes after",
        checklist: [
            ChecklistLine(id: UUID(), text: "Pick a comfy outfit", isDone: true),
            ChecklistLine(id: UUID(), text: "Pack a book", isDone: false),
            ChecklistLine(id: UUID(), text: "Charge headphones", isDone: false),
        ],
        created: Calendar.current.date(byAdding: .day, value: -6, to: .now) ?? .now
    )
}
