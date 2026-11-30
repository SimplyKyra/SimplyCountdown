//
//  WidgetFetchActor.swift
//  CountdownWidget
//
//  All widget and intent SwiftData access goes through this one actor and its one
//  context, the pattern Simply Remember It uses to avoid concurrent-context crashes.
//  It hands out plain `CountdownSnapshot` values, never models.
//

import Foundation
import SwiftData

@ModelActor
actor WidgetFetchActor {
    static let shared = WidgetFetchActor(modelContainer: SharedModelContainer.widgetContainer)

    /// Every countdown, soonest first.
    func allSnapshots() throws -> [CountdownSnapshot] {
        let descriptor = FetchDescriptor<Countdown>(sortBy: [SortDescriptor(\.targetDate)])
        return try modelContext.fetch(descriptor).map(Self.snapshot)
    }

    func snapshot(id: UUID) throws -> CountdownSnapshot? {
        var descriptor = FetchDescriptor<Countdown>(predicate: #Predicate { $0.widgetUUID == id })
        descriptor.fetchLimit = 1
        return try modelContext.fetch(descriptor).first.map(Self.snapshot)
    }

    /// For an unconfigured widget: the next one coming up, else the most recent.
    func defaultSnapshot(now: Date, calendar: Calendar) throws -> CountdownSnapshot? {
        let all = try allSnapshots()
        return all.first { !CountdownCounter.isDone($0.timing, now: now, calendar: calendar) } ?? all.last
    }

    /// Toggles a getting-ready item from the large widget. Saves straight away (the
    /// agreed exception to no-auto-save). The widget's store has CloudKit off; the
    /// app syncs the change next time it runs.
    func toggleChecklistItem(id: UUID) throws {
        var descriptor = FetchDescriptor<ChecklistItem>(predicate: #Predicate { $0.widgetUUID == id })
        descriptor.fetchLimit = 1
        guard let item = try modelContext.fetch(descriptor).first else { return }
        let now = Date.now
        item.isDone.toggle()
        item.lastUpdated = now
        item.countdown?.lastUpdated = now
        try modelContext.save()
    }

    private static func snapshot(_ countdown: Countdown) -> CountdownSnapshot {
        CountdownSnapshot(
            id: countdown.widgetIDPerm,
            title: countdown.title,
            timing: CountdownTiming(
                targetDate: countdown.targetDate,
                hasTime: countdown.hasTime,
                countStyle: countdown.countStyle,
                showSeconds: countdown.showSeconds
            ),
            notes: countdown.sortedNotes.map(\.text),
            dayOfNote: countdown.dayOfNote,
            checklist: countdown.sortedChecklistItems.map {
                CountdownSnapshot.ChecklistLine(id: $0.widgetIDPerm, text: $0.text, isDone: $0.isDone)
            },
            created: countdown.created
        )
    }
}
