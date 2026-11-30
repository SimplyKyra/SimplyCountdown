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

    init(startingWith draft: CountdownDraft = .blank(), onSaved: ((Countdown) -> Void)? = nil) {
        _draft = State(initialValue: draft)
        _startingDraft = State(initialValue: draft)
        self.onSaved = onSaved
    }

    var body: some View {
        AddView(
            modelContext: modelContext,
            content: CountdownForm(draft: $draft, disableSave: $disableSave),
            deleteItem: {}, // nothing was inserted
            beforeSave: save,
            disableSave: $disableSave,
            itemName: "countdown",
            showingAlert: $formAlert,
            hasUnsavedChanges: { !draft.contentEquals(startingDraft) }
        )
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
