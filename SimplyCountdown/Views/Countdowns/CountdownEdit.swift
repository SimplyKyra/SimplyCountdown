//
//  CountdownEdit.swift
//  SimplyCountdown
//
//  Same shape as Simply Remember It's CategoryEdit: fetch by ID, edit a draft,
//  write it back only on Save.
//

import SwiftUI
import SwiftData
import BaseViews
import StandAloneViews

struct CountdownEdit: View {
    @Environment(\.modelContext) private var modelContext

    let countdownID: PersistentIdentifier

    @State private var countdown: Countdown?
    @State private var draft = CountdownDraft.blank()
    @State private var formAlert: AlertIdentifier? = nil
    @State private var disableSave = false
    @State private var loadState: LoadingState = .loading

    var body: some View {
        Group {
            switch loadState {
            case .loaded:
                if let countdown {
                    EditView(
                        modelContext: modelContext,
                        content: CountdownForm(draft: $draft, disableSave: $disableSave),
                        beforeSave: { save(into: countdown) },
                        disableSave: $disableSave,
                        itemName: "countdown",
                        showingAlert: $formAlert,
                        hasUnsavedChanges: { draft.hasChanges(comparedTo: countdown) },
                        wrapInScrollView: false
                    )
                }
            case .failed:
                ContentUnavailableView {
                    Label("Couldn't open this countdown", systemImage: "exclamationmark.triangle")
                } description: {
                    Text("It may have been deleted on another device.")
                } actions: {
                    Button("Try Again", action: load)
                }
            default:
                ProgressView()
            }
        }
        .onAppear(perform: load)
    }

    private func load() {
        // existingModel rather than model(for:), which hands back a placeholder for a
        // row that's gone (lesson from Simply Remember It's CategoryEdit).
        if let fetched: Countdown = try? modelContext.existingModel(for: countdownID), !fetched.isDeleted {
            countdown = fetched
            draft = CountdownDraft(from: fetched)
            loadState = .loaded
        } else {
            loadState = .failed
        }
    }

    private func save(into countdown: Countdown) {
        draft.apply(to: countdown, in: modelContext)
        // Saved here (EditView saves again, harmlessly) so widgets reload with the new data.
        try? modelContext.save()
        CountdownChanges.didChange()
    }
}
