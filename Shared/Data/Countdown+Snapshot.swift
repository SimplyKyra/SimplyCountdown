//
//  Countdown+Snapshot.swift
//  SimplyCountdown
//
//  The one place a Countdown becomes a plain CountdownSnapshot, used by the iOS
//  widget (WidgetFetchActor) and the app's watch sync, so they can't disagree.
//

import Foundation

nonisolated extension Countdown {
    var snapshot: CountdownSnapshot {
        CountdownSnapshot(
            id: widgetIDPerm,
            title: title,
            timing: CountdownTiming(
                targetDate: targetDate,
                hasTime: hasTime,
                countStyle: countStyle,
                showSeconds: showSeconds
            ),
            notes: sortedNotes.map(\.text),
            dayOfNote: dayOfNote,
            checklist: sortedChecklistItems.map {
                CountdownSnapshot.ChecklistLine(id: $0.widgetIDPerm, text: $0.text, isDone: $0.isDone)
            },
            created: created,
            checklistWidgetTimingRaw: checklistWidgetTimingRaw
        )
    }
}
