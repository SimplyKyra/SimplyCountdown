//
//  Countdown.swift
//  SimplyCountdown
//
//  CloudKit rules (as in the sibling apps): no @Attribute(.unique), every property
//  has a default or is optional, every relationship is optional.
//

import Foundation
import SwiftData

@Model
final class Countdown {
    // MARK: Core
    var title: String = ""
    var targetDate: Date = Date.now
    /// False means "just the day": the time part of `targetDate` is ignored.
    var hasTime: Bool = false

    // MARK: Counting
    /// `CountStyle` raw value. Use `countStyle`.
    var countStyleRaw: String = CountStyle.auto.rawValue
    var showSeconds: Bool = false

    // MARK: Notes
    /// Replaces the rotating notes on the day itself.
    var dayOfNote: String? = nil

    // MARK: Getting ready
    /// `ChecklistWidgetTiming` raw value: when the list shows on widgets. Use
    /// `checklistWidgetTiming`.
    var checklistWidgetTimingRaw: Int = ChecklistWidgetTiming.always.rawValue

    // MARK: Calendar link (copied once, never live-synced)
    var calendarEventIdentifier: String? = nil
    /// The event date when it was last copied or confirmed. If the calendar event's
    /// date no longer matches, the app asks before changing anything.
    var calendarLastKnownDate: Date? = nil

    // MARK: Date & tracking
    var created: Date = Date.now
    /// Bumped only on committed saves (Save in the editor, a checklist tick).
    var lastUpdated: Date = Date.now

    // MARK: Stable ID for widgets, intents and the watch snapshot
    var widgetUUID: UUID?
    @Transient var widgetIDPerm: UUID {
        if let widgetUUID { return widgetUUID }
        let newID = UUID()
        widgetUUID = newID
        return newID
    }

    // MARK: Relationships
    @Relationship(deleteRule: .cascade, inverse: \CountdownNote.countdown)
    var notes: [CountdownNote]? = []

    @Relationship(deleteRule: .cascade, inverse: \ChecklistItem.countdown)
    var checklistItems: [ChecklistItem]? = []

    // MARK: Typed accessors
    @Transient var checklistWidgetTiming: ChecklistWidgetTiming {
        get { ChecklistWidgetTiming(rawValue: checklistWidgetTimingRaw) ?? .always }
        set { checklistWidgetTimingRaw = newValue.rawValue }
    }

    @Transient var countStyle: CountStyle {
        get { CountStyle(rawValue: countStyleRaw) ?? .auto }
        set { countStyleRaw = newValue.rawValue }
    }

    @Transient var sortedNotes: [CountdownNote] {
        (notes ?? []).sorted { $0.sortOrder < $1.sortOrder }
    }

    @Transient var sortedChecklistItems: [ChecklistItem] {
        (checklistItems ?? []).sorted { $0.sortOrder < $1.sortOrder }
    }

    init(
        title: String = "",
        targetDate: Date = .now,
        hasTime: Bool = false,
        countStyle: CountStyle = .auto,
        showSeconds: Bool = false,
        dayOfNote: String? = nil,
        calendarEventIdentifier: String? = nil,
        calendarLastKnownDate: Date? = nil
    ) {
        self.title = title
        self.targetDate = targetDate
        self.hasTime = hasTime
        self.countStyleRaw = countStyle.normalized(hasTime: hasTime).rawValue
        self.showSeconds = showSeconds
        self.dayOfNote = dayOfNote
        self.calendarEventIdentifier = calendarEventIdentifier
        self.calendarLastKnownDate = calendarLastKnownDate
        self.widgetUUID = UUID()
    }
}
