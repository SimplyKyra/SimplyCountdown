//
//  CountdownAdd.swift
//  SimplyCountdown
//
//  Nothing is inserted until Save, so Cancel has nothing to delete.
//

import SwiftUI
import SwiftData
import BaseViews

struct CountdownAdd: View {
    @Environment(\.modelContext) private var modelContext

    /// Called with the new countdown after it's saved, so the list can select it.
    var onSaved: ((Countdown) -> Void)? = nil

    @State private var draft: CountdownDraft
    @State private var startingDraft: CountdownDraft
    @State private var formAlert: AlertIdentifier? = nil
    @State private var disableSave = true
    @State private var showCalendarPicker = false

    init(startingWith draft: CountdownDraft = .blank(), onSaved: ((Countdown) -> Void)? = nil) {
        _draft = State(initialValue: draft)
        _startingDraft = State(initialValue: draft)
        self.onSaved = onSaved
    }

    var body: some View {
        AddView(
            modelContext: modelContext,
            content: CountdownForm(
                draft: $draft,
                disableSave: $disableSave,
                onPickFromCalendar: { showCalendarPicker = true }
            ),
            deleteItem: {}, // nothing was inserted
            beforeSave: save,
            disableSave: $disableSave,
            itemName: "countdown",
            showingAlert: $formAlert,
            hasUnsavedChanges: { !draft.contentEquals(startingDraft) }
        )
        .sheet(isPresented: $showCalendarPicker) {
            CalendarEventPicker { event in
                fill(from: event)
            }
        }
    }

    /// Copies the event in. No live link: if it moves, the app asks later.
    private func fill(from event: CalendarEventSummary) {
        draft.title = event.title
        draft.hasTime = !event.isAllDay
        draft.targetDate = event.startDate
        draft.hasTimeChanged()
        draft.calendarEventIdentifier = event.id
        draft.calendarLastKnownDate = event.startDate
        disableSave = !draft.canSave
    }

    private func save() {
        let countdown = Countdown()
        modelContext.insert(countdown)
        draft.apply(to: countdown, in: modelContext)
        countdown.created = .now
        // Saved here (AddView saves again, harmlessly) so widgets reload with the new data.
        try? modelContext.save()
        CountdownChanges.didChange()
        onSaved?(countdown)
    }
}

#Preview {
    CountdownAdd()
        .modelContainer(PreviewSampleData.container)
}
